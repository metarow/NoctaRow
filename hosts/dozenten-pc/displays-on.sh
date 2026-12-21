#!/usr/bin/env bash
# Turn all outputs back on after the idle screen-off, and retry.
# Sway 1.12 fails to power on the DisplayLink output (evdi) when all outputs
# are powered on together ("Backend commit failed"); a second try works.
# Called by noctalia: resume_command of [idle.behavior.screen-off].
set -euo pipefail

all_on() {
  swaymsg -r -t get_outputs |
    python3 -I -c 'import json, sys
sys.exit(any(o["active"] and not o["power"] for o in json.load(sys.stdin)))'
}

# Let noctalia's own power-on finish first, then retry for about 20 s
# (after suspend the USB adapter may need a moment).
for _ in {1..20}; do
  sleep 1
  if all_on; then
    exit 0
  fi
  swaymsg 'output * power on' >/dev/null || true
done
echo "displays-on: some outputs are still off" >&2
exit 1
