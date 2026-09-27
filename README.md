# Embedded Linux Device Platform 
# [Raspberry Pi 3 Model B]

A Raspberry Pi 3 Model B platform project covering an ARM64 cross-build, a locally built U-Boot bootloader, Linux, a C++ device probe managed by systemd, and versioned application deployment with rollback.

## What runs on the Pi

The verified boot path is:

**Raspberry Pi firmware → U-Boot → extlinux configuration → Linux → systemd → C++ probe**

A systemd timer runs the probe every minute. It reads the Pi model, chip temperature, and uptime, then writes them to the journal. An invalid temperature reading causes the program to exit with an error.

Application releases live under `/opt/device-platform/releases/`. The `current` symlink selects the active release. `deploy/install-on-pi.sh` switches the symlink, starts the service as a health check, and restores the previous release if that check fails.

## Repository map

| Path | Purpose |
| --- | --- |
| `app/src/main.cpp` | C++ device probe |
| `systemd/` | Service and timer units |
| `deploy/install-on-pi.sh` | Versioned installation and rollback |
| `tests/failing-release.cpp` | Deliberately failing release for the rollback test |
| `tests/verify-rollback-on-pi.sh` | Check that rollback restores a working release |
| `bootloader/build.sh` | Build U-Boot from a pinned upstream revision and local patch |
| `bootloader/patches/` | Pi 3 bootflow inspection change |
| `bootloader/extlinux.conf.example` | Linux handoff settings used for the verified boot |
| `docs/boot-investigation.md` | Boot attempts, observations, and remaining uncertainty |
| `docs/validation.md` | Installation and test results |

## Build

On the Ubuntu laptop, cross-compile the application for ARM64:

```bash
mkdir -p build
aarch64-linux-gnu-g++ -std=c++17 -O2 -Wall -Wextra \
  -o build/pi-temperature app/src/main.cpp
```

`build/` contains generated files and is excluded from Git.

To build U-Boot, obtain upstream tag `v2026.07` and run:

```bash
bash bootloader/build.sh ~/u-boot-rpi3
```

The script checks upstream commit `ece349ade2973e220f524ce59e59711cc919263f`, extracts a clean source tree, applies the local patch, verifies `CONFIG_BOOTSTD_FULL=y`, and builds U-Boot separately from the upstream checkout. It prints the paths to the resulting ELF and `u-boot.bin`.

## Bootloader status

On 27 September 2026, the Pi booted with `enable_uart=1` and `kernel=u-boot-hdmi.bin` in `/boot/firmware/config.txt`. The FAT boot partition also contained `extlinux/extlinux.conf`, which names the Linux kernel, initramfs, device tree, and root filesystem.

Linux received the command line from the extlinux `APPEND` entry, then reached Debian's local login and accepted SSH. The systemd timer and C++ probe ran successfully after boot. These observations provide strong evidence for the U-Boot-to-Linux handoff; a U-Boot banner or early console transcript was not captured.

Earlier U-Boot attempts did not reach a network-accessible Linux system. Their failure point remains unknown, and the successful test does not establish whether `enable_uart=1` fixed them. See `docs/boot-investigation.md` for the investigation.

The example extlinux configuration contains `root=PARTUUID=f96b5b3b-02`, which identifies **this SD card's** root partition. Check and update that value before using another card. Keep a backup of a working `config.txt` before changing the boot path.

## Deploy and inspect

Copy the built application and deployment script from the laptop:

```bash
scp build/pi-temperature deploy/install-on-pi.sh ana@rpi3-lab.lan:/home/ana/
ssh ana@rpi3-lab.lan
```

On a Pi with the included systemd units already installed, run:

```bash
sudo bash ~/install-on-pi.sh ~/pi-temperature
readlink -f /opt/device-platform/current
journalctl -u pi-temperature.service -n 20 --no-pager
systemctl list-timers --all pi-temperature.timer --no-pager
```

`readlink` shows the active release. The journal shows the probe's output and service errors; `list-timers` shows its schedule. See `docs/validation.md` for initial unit installation and the tested rollback procedure.

A deliberately failing release was deployed during testing. The health check rejected it, restored the previous working release, and left the timer active. The test establishes rollback after an immediate service failure; it does not test power loss or failures that appear later.
