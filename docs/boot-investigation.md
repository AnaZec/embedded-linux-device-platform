# U-Boot bring-up investigation — Raspberry Pi 3 Model B

## Intended boot path

Raspberry Pi firmware → U-Boot → extlinux configuration → Linux kernel, initramfs and device tree → Debian root filesystem.

On 27 September 2026, the Pi booted with kernel=u-boot-hdmi.bin and enable_uart=1 under [all] in /boot/firmware/config.txt. The earlier direct-boot configuration is saved as config.txt.working.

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

## Successful hardware boot

With an HDMI monitor attached, the Pi reached Debian's local login and accepted SSH. The firmware configuration selected `u-boot-hdmi.bin`. Linux reported this command line:

`console=ttyS0,115200 console=tty1 root=PARTUUID=f96b5b3b-02 rootfstype=ext4 rootwait rw cfg80211.ieee80211_regdom=RS`

It matches the `APPEND` line in `extlinux/extlinux.conf`, providing strong evidence that U-Boot read the extlinux configuration and started Linux. The U-Boot banner was not captured, so this result does not identify why the earlier attempts failed.

The `pi-temperature.timer` was active after boot. This boot's journal recorded successful runs of the C++ application, reporting the Pi 3 Model B model, temperature and uptime.

## Emulator result and remaining uncertainty

QEMU 8.2.2 was tried with the `raspi3b` machine and both the U-Boot binary and ELF. Neither emulated serial port produced output. That result did not predict the physical Pi boot.

The successful physical boot used `enable_uart=1`. We have not established whether its absence caused the earlier failures. No U-Boot banner or early console transcript was captured.
