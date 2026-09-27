#!/usr/bin/env bash
set -euo pipefail

project=$(cd "$(dirname "$0")/.." && pwd)
upstream=${1:?Usage: bash bootloader/build.sh PATH_TO_UBOOT_CHECKOUT}
baseline=ece349ade2973e220f524ce59e59711cc919263f

actual=$(git -C "$upstream" rev-parse 'v2026.07^{commit}')
if [ "$actual" != "$baseline" ]; then
    echo "Unexpected U-Boot v2026.07 commit: $actual" >&2
    exit 1
fi

mkdir -p "$project/build"
work=$(mktemp -d "$project/build/u-boot.XXXXXXXX")
mkdir -p "$work/src" "$work/out"

git -C "$upstream" archive "$baseline" | tar -x -C "$work/src"

(
    cd "$work/src"
    GIT_CEILING_DIRECTORIES="$project" git apply -v \
        "$project/bootloader/patches/0001-rpi3-enable-full-bootflow-inspection.patch"
    grep -qx 'CONFIG_BOOTSTD_FULL=y' configs/rpi_3_defconfig

    make O="$work/out" CROSS_COMPILE=aarch64-linux-gnu- rpi_3_defconfig
    grep -qx 'CONFIG_BOOTSTD_FULL=y' "$work/out/.config"

    make O="$work/out" CROSS_COMPILE=aarch64-linux-gnu- -j4
)

test -s "$work/out/u-boot.bin"
printf 'U-Boot ELF: %s\nU-Boot binary: %s\n' \
    "$work/out/u-boot" "$work/out/u-boot.bin"
