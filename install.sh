#!/usr/bin/bash
# Copyright (C) 2026 Cristiano Castro
# SPDX-License-Identifier: GPL-3.0-or-later
set -e
cd "$(dirname "$0")"
install -m 755 auto-power-profile.sh /usr/local/bin/auto-power-profile.sh
install -m 644 99-power-profile.rules /etc/udev/rules.d/99-power-profile.rules
install -m 644 battery-watcher.service battery-watcher.timer /etc/systemd/system/
udevadm control --reload-rules
systemctl daemon-reload
systemctl enable --now tuned.service
systemctl enable --now battery-watcher.timer
systemctl start battery-watcher.service
tuned-adm active
