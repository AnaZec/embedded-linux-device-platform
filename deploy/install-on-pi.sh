#!/usr/bin/env bash
set -euo pipefail

candidate=${1:?Usage: sudo bash install-on-pi.sh PATH_TO_NEW_BINARY}
base=/opt/device-platform
service=pi-temperature.service
timer=pi-temperature.timer

if [ "$(id -u)" -ne 0 ]; then
    echo "Run this script with sudo on the Pi" >&2
    exit 2
fi

if [ ! -f "$candidate" ]; then
    echo "Candidate binary not found: $candidate" >&2
    exit 2
fi

previous=$(readlink -f "$base/current")
version=$(sha256sum "$candidate" | cut -d ' ' -f1)
release="$base/releases/$version"

mkdir -p "$release"
install -m 0755 "$candidate" "$release/pi-temperature"

timer_was_active=0
if systemctl is-active --quiet "$timer"; then
    timer_was_active=1
    systemctl stop "$timer"
fi

restore_timer() {
    if [ "$timer_was_active" -eq 1 ]; then
        systemctl start "$timer"
    fi
}
trap restore_timer EXIT

staged="$base/.current.$$"
ln -s "$release" "$staged"
mv -Tf "$staged" "$base/current"

if systemctl start "$service"; then
    echo "DEPLOYED: $release"
    exit 0
fi

echo "Health check failed; restoring $previous" >&2
staged="$base/.rollback.$$"
ln -s "$previous" "$staged"
mv -Tf "$staged" "$base/current"
systemctl reset-failed "$service"

if systemctl start "$service"; then
    echo "ROLLBACK SUCCEEDED: $previous" >&2
else
    echo "ROLLBACK FAILED: inspect systemd journal" >&2
fi
exit 1
