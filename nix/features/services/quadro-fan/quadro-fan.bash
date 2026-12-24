#!/usr/bin/env bash
# Sets Aquacomputer QUADRO fan speeds from one of its temperature sensors.

: "${SENSOR:=Sensor 4}" "${FANS:=fan1 fan2 fan3 fan4}"
: "${CURVE:=35:45 40:70 45:90 47:100}" "${STEP:=3}" "${INTERVAL:=5}" "${EXIT_DUTY:=70}"

# The kernel driver cannot switch a fan to a fixed speed, so write to the device directly.
set_fans() {
    local fan
    for fan in $FANS; do
        liquidctl --match quadro --direct-access set "$fan" speed "$1"
    done
}

# duty_for <temperature in tenths of °C>
# Interpolates between the "<°C>:<duty %>" points of CURVE.
duty_for() {
    local temp=$1 point at duty last_at last_duty
    for point in $CURVE; do
        at=$((${point%:*} * 10)) duty=${point#*:}
        if ((temp <= at)); then
            [[ -v last_at ]] && duty=$((last_duty + (duty - last_duty) * (temp - last_at) / (at - last_at)))
            break
        fi
        last_at=$at last_duty=$duty
    done
    echo "$duty"
}

# Fans keep their last speed once nothing sets it, so leave them at a safe one.
trap 'set_fans "$EXIT_DUTY"' EXIT

current=-100
while true; do
    temp=$(liquidctl --match quadro status --json \
        | jq -e --arg key "$SENSOR" '.[0].status[] | select(.key == $key) | .value * 10 | round')
    duty=$(duty_for "$temp")
    change=$((duty - current))

    if ((${change#-} >= STEP)); then
        echo "$((temp / 10))°C: $duty%"
        set_fans "$duty"
        current=$duty
    fi

    sleep "$INTERVAL"
done
