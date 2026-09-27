#!/usr/bin/env bash
set -euo pipefail

deployer=${1:?Usage: sudo bash verify-rollback-on-pi.sh DEPLOYER BAD_BINARY}
bad_binary=${2:?Usage: sudo bash verify-rollback-on-pi.sh DEPLOYER BAD_BINARY}

if [ "$(id -u)" -ne 0 ]; then
    echo "Run this test with sudo on the Pi" >&2
    exit 2
fi

before=$(readlink -f /opt/device-platform/current)

if bash "$deployer" "$bad_binary"; then
    echo "FAIL: the broken release was accepted" >&2
    exit 1
fi

after=$(readlink -f /opt/device-platform/current)
if [ "$after" != "$before" ]; then
    echo "FAIL: active release changed after rollback" >&2
    exit 1
fi

systemctl start pi-temperature.service
systemctl is-active --quiet pi-temperature.timer
echo "PASS: bad release rejected, old release runs, timer active"
