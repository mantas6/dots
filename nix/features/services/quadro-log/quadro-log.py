"""Logs Aquacomputer QUADRO and system temperatures and load to a CSV file."""
import csv
import os
import sys
import time
from datetime import datetime
from pathlib import Path

from liquidctl import find_liquidctl_devices

INTERVAL = float(os.environ.get("INTERVAL", 10))
HWMON = Path("/sys/class/hwmon")
CPU_TIMES = Path("/proc/stat")
CPU_ENERGY = Path("/sys/class/powercap/intel-rapl:0")

# Temperatures in °C, speeds in rpm, load in %, power in W
QUADRO = (
    [f"Sensor {n}" for n in range(1, 5)]
    + [f"Fan {n} speed" for n in range(1, 5)]
    + [f"Fan {n} power" for n in range(1, 5)]
)
SYSTEM = [
    "CPU temp", "GPU temp", "SSD temp",
    "CPU load", "GPU load",
    "CPU power", "GPU power",
]


def read(path, scale=1):
    """Number in a file, or None when it is missing or cannot be read."""
    try:
        return int(path.read_text()) / scale
    except (OSError, ValueError):
        return None


def chip(name, rank=lambda directory: 0):
    """Directory of the hwmon chip with this name that ranks highest."""
    found = [
        file.parent for file in sorted(HWMON.glob("hwmon*/name"))
        if file.read_text().strip() == name
    ]
    return max(found, key=rank, default=HWMON / "missing")


def gpu_memory(directory):
    return read(directory / "device/mem_info_vram_total") or 0


def counters():
    """Running totals that CPU load and power are worked out from."""
    times = [int(n) for n in CPU_TIMES.read_text().split("\n")[0].split()[1:9]]
    energy = read(CPU_ENERGY / "energy_uj")
    return time.monotonic(), sum(times), times[3] + times[4], energy


def system(before, now):
    """System readings, with CPU load and power averaged since `before`."""
    seconds, total, idle = (b - a for a, b in zip(before[:3], now[:3]))
    # A CPU's integrated GPU uses the same driver and has less memory
    gpu = chip("amdgpu", gpu_memory)
    row = {
        "CPU temp": read(chip("k10temp") / "temp1_input", 1000),
        "GPU temp": read(gpu / "temp1_input", 1000),
        "SSD temp": read(chip("nvme") / "temp1_input", 1000),
        "CPU load": 100 * (1 - idle / total),
        "GPU load": read(gpu / "device/gpu_busy_percent"),
        "GPU power": read(gpu / "power1_average", 1e6)
        or read(gpu / "power1_input", 1e6),
    }
    # The energy counter is missing on some CPUs
    if None not in (before[3], now[3]):
        energy = now[3] - before[3]
        # It starts again from zero after reaching its maximum
        if energy < 0:
            energy += read(CPU_ENERGY / "max_energy_range_uj") or 0
        if energy >= 0:
            row["CPU power"] = energy / 1e6 / seconds
    return row


def main():
    quadro = next(find_liquidctl_devices(match="quadro"), None)
    if not quadro:
        sys.exit("QUADRO not found")

    path = Path(sys.argv[1])
    is_new = not path.exists() or path.stat().st_size == 0
    with quadro.connect(), path.open("a", newline="") as file:
        log = csv.DictWriter(file, ["Time"] + QUADRO + SYSTEM, restval="",
                             extrasaction="ignore")
        if is_new:
            log.writeheader()

        before = counters()
        while True:
            time.sleep(INTERVAL)
            now = counters()
            row = {key: value for key, value, _ in quadro.get_status()}
            row.update(system(before, now))
            before = now

            log.writerow({
                "Time": datetime.now().isoformat(timespec="seconds"),
                **{k: v if v is None else round(v, 2) for k, v in row.items()},
            })
            file.flush()


if __name__ == "__main__":
    main()
