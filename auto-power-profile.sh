#!/usr/bin/bash
# Copyright (C) 2026 Cristiano Castro
# SPDX-License-Identifier: GPL-3.0-or-later
# Switches the Tuned profile based on AC status and battery level.
set -u

AC=/sys/class/power_supply/ACAD/online
BAT=/sys/class/power_supply/BAT1/capacity
THRESHOLD=20
TIMER=battery-watcher.timer
STATE=/run/auto-power-profile.ac

[[ -r $AC && -r $BAT ]] || { echo "power_supply paths not found" >&2; exit 1; }

ac=$(<"$AC")
cap=$(<"$BAT")

prev_ac=$(cat "$STATE" 2>/dev/null || echo "")
echo "$ac" > "$STATE"

if [[ $ac == 1 ]]; then
    target=throughput-performance
    systemctl stop --no-block "$TIMER" 2>/dev/null   # polling only needed on battery
elif [[ $prev_ac == 1 ]]; then
    target=balanced-battery   # charger just unplugged: always start on balanced
    systemctl start --no-block "$TIMER" 2>/dev/null
elif (( cap <= THRESHOLD )); then
    target=powersave
    systemctl start --no-block "$TIMER" 2>/dev/null
else
    target=balanced-battery
    systemctl start --no-block "$TIMER" 2>/dev/null
fi

current=$(tuned-adm active 2>/dev/null | sed -n 's/^Current active profile: //p')
if [[ $current == "$target" ]]; then
    exit 0   # nothing to do
fi

logger -t auto-power-profile "ac=$ac capacity=$cap: $current -> $target"
tuned-adm profile "$target"
