# U-Boot bring-up investigation — Raspberry Pi 3 Model B

## Intended boot path

Raspberry Pi firmware → U-Boot → extlinux configuration → Linux kernel, initramfs and device tree → Debian root filesystem.

The working system currently uses Raspberry Pi firmware to start Linux directly. Its `/boot/firmware/config.txt` does not select `u-boot.bin`.

## Build and handoff files

- U-Boot upstream tag: `v2026.07`
- Verified upstream commit: `ece349ade2973e220f524ce59e59711cc919263f`
- Board configuration: `rpi_3_defconfig`, for 64-bit Pi 3 Model B
- Local patch: enables `CONFIG_BOOTSTD_FULL=y`
- `bootloader/build.sh`: extracts fresh upstream source, applies the patch, checks the generated configuration, and builds an isolated `u-boot.bin`
- `bootloader/extlinux.conf.example`: copy of the handoff configuration placed on the Pi

The extlinux file names `/kernel8.img`, `/initramfs8`, and `/bcm2710-rpi-3-b.dtb`. Its root argument is `PARTUUID=f96b5b3b-02`, which was recorded for this SD card. A different card needs its own root identifier.

## Hardware attempt and observations

Setting `kernel=u-boot.bin` under `[all]` in the Pi firmware configuration selected U-Boot as the firmware's next image. After the attempted boot, SSH did not become reachable. During one attempt, the red power LED remained on and green activity was not observed.

A diagnostic U-Boot build was also tried with a boot command intended to save a `boot_probe` variable to `uboot.env`. No `uboot.env` file appeared on the FAT boot partition. This does **not** prove that U-Boot never ran: initialization might have stopped before the command, or saving the environment might have failed.

Persistent Linux journaling was enabled, but it cannot show U-Boot's early output. There was no HDMI or 3.3 V UART console attached during these attempts.

## What is still unknown

The observed SSH failure does not locate the stopping point. Possibilities include firmware loading, U-Boot initialization, storage discovery, reading extlinux, Linux startup, or network startup. No one of these has been established as the cause.

The Pi was recovered by restoring the backed-up working `config.txt` on the SD card. Debian and SSH worked again. The U-Boot binary may remain on the boot partition, but the working `config.txt` does not select it.

## Next controlled test

Capture an early console before another boot switch. Record:

1. Whether U-Boot prints its banner.
2. Whether it detects the SD card and finds `extlinux/extlinux.conf`.
3. Whether it loads the named kernel, initramfs and device tree.
4. Whether Linux starts and uses the intended root partition.

Keep the working `config.txt` backup available for recovery. A successful U-Boot build on the laptop is a build result; a successful Pi boot requires observing the hardware handoff.
