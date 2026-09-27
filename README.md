# Embedded Linux Device Platform — Raspberry Pi 3 Model B

A Raspberry Pi 3 Model B platform project covering an ARM64 cross-build, U-Boot configuration, a Linux device probe managed by systemd, and versioned application deployment with automatic rollback after a failed service run.

## What runs on the Pi

The working boot path is Raspberry Pi firmware → Linux → systemd. A timer starts a C++ program every minute. The program reads the Pi chip temperature from `/sys/class/thermal/thermal_zone0/temp` and writes the result to the systemd journal.

The application lives under `/opt/device-platform/releases/`. The `current` symlink selects the active release. `deploy/install-on-pi.sh` switches that link, runs the systemd service as a health check, and restores the previous release if the check fails.

## Repository map

| Path | Purpose |
| --- | --- |
| `app/src/main.cpp` | Temperature probe |
| `systemd/` | Service and timer units |
| `deploy/install-on-pi.sh` | Versioned install and rollback |
| `tests/failing-release.cpp` | Deliberately failing ARM64 release for the rollback test |
| `bootloader/build.sh` | Build U-Boot from a pinned upstream revision and local patch |
| `bootloader/patches/` | Pi 3 bootflow inspection change |
| `bootloader/extlinux.conf.example` | Linux handoff settings used in the U-Boot experiment |

## Build

On the Ubuntu laptop, build the application for ARM64:

```bash
mkdir -p build
aarch64-linux-gnu-g++ -std=c++17 -O2 -Wall -Wextra \
  -o build/pi-temperature app/src/main.cpp
```

`build/` holds generated files and is excluded from Git.

For U-Boot, clone upstream tag `v2026.07` and run:

```bash
bash bootloader/build.sh ~/u-boot-rpi3
```

The script verifies upstream commit `ece349ade2973e220f524ce59e59711cc919263f`, extracts fresh source, applies the local patch, verifies `CONFIG_BOOTSTD_FULL=y`, and creates an isolated U-Boot build. Its printed paths identify the resulting ELF and binary.

## Deploy and inspect

Copy the built application and deployment script to the Pi:

```bash
scp build/pi-temperature deploy/install-on-pi.sh ana@rpi3-lab.lan:/home/ana/
ssh ana@rpi3-lab.lan
```

On a Pi with the included systemd units already installed, deploy and inspect it:

```bash
sudo bash ~/install-on-pi.sh ~/pi-temperature
readlink -f /opt/device-platform/current
journalctl -u pi-temperature.service -n 20 --no-pager
systemctl list-timers --all pi-temperature.timer --no-pager
```

`readlink` identifies the active release. The journal shows service runs and errors; `list-timers` shows the schedule. See `docs/validation.md` for the initial installation and tested rollback procedure.

## Bootloader status

The U-Boot build is verified on the laptop. A previous attempt to boot the Pi through U-Boot did not reach a network-accessible Linux system. Without early boot output, the failure point is unknown. The Pi currently boots through its working Raspberry Pi firmware configuration. `bootloader/extlinux.conf.example` contains a root `PARTUUID` specific to this SD card; it must be checked against the target card before use.

The application deployment and rollback have been tested on the Pi. U-Boot booting on the Pi remains to be diagnosed; see `docs/boot-investigation.md`.
