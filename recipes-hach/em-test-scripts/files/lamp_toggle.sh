#!/bin/bash
# lamp_toggle.sh — Toggle Lamp_EN (GPIO1_IO26) at 25% duty cycle
#
# Period: 4 seconds   ON: 1 second   OFF: 3 seconds
# GPIO:   GPIO1_IO26 → sysfs gpio26
#
# Usage:
#   ./lamp_toggle.sh          # run until Ctrl+C
#   ./lamp_toggle.sh --cycles 10  # run for N on/off cycles then stop

set -euo pipefail

GPIO=26
GPIO_PATH="/sys/class/gpio/gpio${GPIO}"
ON_SEC=1
OFF_SEC=3
CYCLES=0  # 0 = run forever

# ── Argument parsing ──────────────────────────────────────────────────────────
while [[ $# -gt 0 ]]; do
    case "$1" in
        --cycles) CYCLES="$2"; shift 2 ;;
        *) echo "Usage: $0 [--cycles N]" >&2; exit 1 ;;
    esac
done

# ── Cleanup on exit ───────────────────────────────────────────────────────────
cleanup() {
    echo "0" > "${GPIO_PATH}/value" 2>/dev/null || true
    echo "${GPIO}" > /sys/class/gpio/unexport 2>/dev/null || true
    echo ""
    echo "Lamp OFF — GPIO${GPIO} unexported."
}
trap cleanup EXIT INT TERM

# ── Export and configure GPIO ─────────────────────────────────────────────────
if [[ ! -d "${GPIO_PATH}" ]]; then
    echo "${GPIO}" > /sys/class/gpio/export
    sleep 0.05
fi
echo "out" > "${GPIO_PATH}/direction"
echo "0"  > "${GPIO_PATH}/value"

echo "Lamp toggle started: GPIO${GPIO}  ON=${ON_SEC}s  OFF=${OFF_SEC}s  (25% duty, $((ON_SEC + OFF_SEC))s period)"
echo "Press Ctrl+C to stop."

# ── Toggle loop ───────────────────────────────────────────────────────────────
count=0
while true; do
    # ON
    echo "1" > "${GPIO_PATH}/value"
    printf "[%s] Lamp ON\n" "$(date '+%H:%M:%S')"
    sleep "${ON_SEC}"

    # OFF
    echo "0" > "${GPIO_PATH}/value"
    printf "[%s] Lamp OFF\n" "$(date '+%H:%M:%S')"
    sleep "${OFF_SEC}"

    count=$((count + 1))
    [[ "${CYCLES}" -gt 0 && "${count}" -ge "${CYCLES}" ]] && break
done

echo "Done — ${count} cycle(s) completed."
