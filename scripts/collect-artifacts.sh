#!/usr/bin/env bash
#
# Collect only the firmware files belonging to the AX3000T stock-layout profile
# (used with the hanwckf multi-layout U-Boot `default` layout).
# OpenWrt U-Boot Mod (ubootmod) images and bootloader components are never copied.
#
# Usage: scripts/collect-artifacts.sh <bin-target-dir> <output-dir>

set -euo pipefail

if [ "$#" -ne 2 ]; then
  echo "Usage: $0 <bin-target-dir> <output-dir>" >&2
  exit 2
fi

BIN_DIR="$1"
OUT_DIR="$2"
PROFILE="xiaomi_mi-router-ax3000t"
PROFILE_MARK="-mediatek-filogic-${PROFILE}-"

if [ ! -d "$BIN_DIR" ]; then
  echo "ERROR: target output directory not found: $BIN_DIR" >&2
  exit 1
fi

rm -rf "$OUT_DIR"
mkdir -p "$OUT_DIR"

shopt -s nullglob
candidates=("$BIN_DIR"/*"$PROFILE_MARK"*)

if [ "${#candidates[@]}" -eq 0 ]; then
  echo "ERROR: no files for profile '${PROFILE}' were found in $BIN_DIR" >&2
  exit 1
fi

have_sysupgrade=0
have_factory_ubi=0
have_initramfs_kernel=0

for src in "${candidates[@]}"; do
  base="$(basename "$src")"
  case "$base" in
    *-ubootmod-*)
      echo "Excluded OpenWrt U-Boot Mod image (not for stock/default layout): $base"
      ;;
    *-squashfs-sysupgrade.bin)
      cp -f "$src" "$OUT_DIR/$base"
      have_sysupgrade=1
      ;;
    *-initramfs-factory.ubi)
      cp -f "$src" "$OUT_DIR/$base"
      have_factory_ubi=1
      ;;
    *-initramfs-kernel.bin)
      cp -f "$src" "$OUT_DIR/$base"
      have_initramfs_kernel=1
      ;;
    *-preloader.bin|*-bl31-uboot.fip)
      echo "Excluded bootloader component (do not use as a normal upgrade image): $base"
      ;;
    *)
      echo "Ignoring unexpected file for profile '${PROFILE}': $base"
      ;;
  esac
done

if [ "$have_sysupgrade" -ne 1 ]; then
  echo "ERROR: required sysupgrade image (*-squashfs-sysupgrade.bin) was not found for profile '${PROFILE}'" >&2
  exit 1
fi

if [ "$have_factory_ubi" -ne 1 ]; then
  echo "ERROR: expected initramfs factory image (*-initramfs-factory.ubi) was not found for profile '${PROFILE}'" >&2
  echo "       CONFIG_TARGET_ROOTFS_INITRAMFS must be enabled and the device definition must still create it." >&2
  exit 1
fi

if [ "$have_initramfs_kernel" -ne 1 ]; then
  echo "WARNING: initramfs kernel image (*-initramfs-kernel.bin) was not found; continuing without it" >&2
fi

# Extra safety guard: never allow an OpenWrt U-Boot Mod image into the output directory.
if compgen -G "$OUT_DIR/*ubootmod*" > /dev/null; then
  echo "ERROR: OpenWrt U-Boot Mod image detected in collected output; refusing to publish" >&2
  exit 1
fi

echo "Collected firmware for profile '${PROFILE}' (stock layout / hanwckf U-Boot default):"
for f in "$OUT_DIR"/*; do
  echo "  - $(basename "$f")"
done
