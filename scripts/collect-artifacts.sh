#!/usr/bin/env bash
#
# Collect only the firmware files belonging to the AX3000T U-Boot Mod profile.
# Stock-layout images and bootloader components (preloader/FIP) are never copied.
#
# Usage: scripts/collect-artifacts.sh <bin-target-dir> <output-dir>

set -euo pipefail

if [ "$#" -ne 2 ]; then
  echo "Usage: $0 <bin-target-dir> <output-dir>" >&2
  exit 2
fi

BIN_DIR="$1"
OUT_DIR="$2"
PROFILE="xiaomi_mi-router-ax3000t-ubootmod"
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
have_recovery=0
have_factory_ubi=0

for src in "${candidates[@]}"; do
  base="$(basename "$src")"
  case "$base" in
    *-squashfs-sysupgrade.itb)
      cp -f "$src" "$OUT_DIR/$base"
      have_sysupgrade=1
      ;;
    *-initramfs-recovery.itb)
      cp -f "$src" "$OUT_DIR/$base"
      have_recovery=1
      ;;
    *-initramfs-factory.ubi)
      cp -f "$src" "$OUT_DIR/$base"
      have_factory_ubi=1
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
  echo "ERROR: required sysupgrade image (*-squashfs-sysupgrade.itb) was not found for profile '${PROFILE}'" >&2
  exit 1
fi

if [ "$have_recovery" -ne 1 ]; then
  echo "ERROR: required recovery image (*-initramfs-recovery.itb) was not found for profile '${PROFILE}'" >&2
  echo "       CONFIG_TARGET_ROOTFS_INITRAMFS must be enabled and the device definition must still create it." >&2
  exit 1
fi

if [ "$have_factory_ubi" -ne 1 ]; then
  echo "ERROR: expected initramfs factory image (*-initramfs-factory.ubi) was not found for profile '${PROFILE}'" >&2
  exit 1
fi

# Extra safety guard: never allow a stock-layout image into the output directory.
if compgen -G "$OUT_DIR/*xiaomi_mi-router-ax3000t-squashfs-*" > /dev/null; then
  echo "ERROR: stock-layout image detected in collected output; refusing to publish" >&2
  exit 1
fi

echo "Collected firmware for profile '${PROFILE}':"
for f in "$OUT_DIR"/*; do
  echo "  - $(basename "$f")"
done
