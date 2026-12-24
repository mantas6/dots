"""Sets Aquacomputer QUADRO fan speeds from one of its temperature sensors."""
import os
import signal
import sys
import time

from liquidctl import find_liquidctl_devices

SENSOR = os.environ.get("SENSOR", "Sensor 4")
FANS = os.environ.get("FANS", "fan1 fan2 fan3 fan4").split()
# "<°C>:<duty %>" points, interpolated in between
CURVE = [
    tuple(map(float, point.split(":")))
    for point in os.environ.get("CURVE", "35:45 40:70 45:90 47:100").split()
]
STEP = int(os.environ.get("STEP", 3))
INTERVAL = float(os.environ.get("INTERVAL", 5))
EXIT_DUTY = int(os.environ.get("EXIT_DUTY", 70))


def duty_for(temp):
    if temp <= CURVE[0][0]:
        return round(CURVE[0][1])
    for (t0, d0), (t1, d1) in zip(CURVE, CURVE[1:]):
        if temp <= t1:
            return round(d0 + (d1 - d0) * (temp - t0) / (t1 - t0))
    return round(CURVE[-1][1])


def read_temp(quadro):
    for key, value, _ in quadro.get_status():
        if key == SENSOR:
            return value
    sys.exit(f"No reading for {SENSOR}")


def set_fans(quadro, duty):
    # The kernel driver cannot switch a fan to a fixed speed, so write to
    # the device directly.
    for fan in FANS:
        quadro.set_fixed_speed(fan, duty, direct_access=True)


def main():
    quadro = next(find_liquidctl_devices(match="quadro"), None)
    if not quadro:
        sys.exit("QUADRO not found")
    # Exit through the finally block when systemd stops the service
    signal.signal(signal.SIGTERM, lambda *_: sys.exit())

    current = None
    with quadro.connect():
        try:
            while True:
                temp = read_temp(quadro)
                duty = duty_for(temp)
                if current is None or abs(duty - current) >= STEP:
                    print(f"{temp:.1f}°C: {duty}%", flush=True)
                    set_fans(quadro, duty)
                    current = duty
                time.sleep(INTERVAL)
        finally:
            # Fans keep their last speed once nothing sets it, so leave
            # them at a safe one.
            set_fans(quadro, EXIT_DUTY)


if __name__ == "__main__":
    main()
