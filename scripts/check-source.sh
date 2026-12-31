#!/usr/bin/env bash
#
# Validate that the checked-out ImmortalWrt source still contains the expected
# Xiaomi Mi Router AX3000T V1 U-Boot Mod device definition and partition layout.
#
# Usage: scripts/check-source.sh <immortalwrt-source-dir>

set -euo pipefail

if [ "$#" -ne 1 ]; then
  echo "Usage: $0 <immortalwrt-source-dir>" >&2
  exit 2
fi

SRC="$1"
PROFILE="xiaomi_mi-router-ax3000t-ubootmod"
DTS_BASE="xiaomi-mi-router-ax3000t"
DTS_DEVICE="xiaomi-mi-router-ax3000t-ubootmod"
FILOGIC_MK="$SRC/target/linux/mediatek/image/filogic.mk"
DTS="$SRC/target/linux/mediatek/dts/mt7981b-${DTS_DEVICE}.dts"
DTSI="$SRC/target/linux/mediatek/dts/mt7981b-${DTS_BASE}.dtsi"
TARGET_MK="$SRC/target/linux/mediatek/Makefile"

for f in "$FILOGIC_MK" "$DTS" "$DTSI" "$TARGET_MK"; do
  if [ ! -f "$f" ]; then
    echo "ERROR: required source file is missing: $f" >&2
    exit 1
  fi
done

if ! grep -q "^define Device/${PROFILE}$" "$FILOGIC_MK"; then
  echo "ERROR: device profile '${PROFILE}' was not found in $FILOGIC_MK" >&2
  exit 1
fi

PROFILE_BLOCK="$(awk -v p="define Device/${PROFILE}" '$0 == p {found=1} found {print} found && /^endef$/ {exit}' "$FILOGIC_MK")"

if [ -z "$PROFILE_BLOCK" ]; then
  echo "ERROR: could not extract device profile block for ${PROFILE}" >&2
  exit 1
fi

check_block_contains() {
  local expected="$1"
  if ! grep -Fq "$expected" <<< "$PROFILE_BLOCK"; then
    echo "ERROR: device definition changed; expected '${expected}' in ${PROFILE}" >&2
    echo "--- device definition block ---" >&2
    printf '%s\n' "$PROFILE_BLOCK" >&2
    echo "-------------------------------" >&2
    exit 1
  fi
}

check_block_contains "DEVICE_VENDOR := Xiaomi"
check_block_contains "DEVICE_MODEL := Mi Router AX3000T"
check_block_contains "DEVICE_VARIANT := (OpenWrt U-Boot layout)"
check_block_contains "DEVICE_DTS := mt7981b-${DTS_DEVICE}"
check_block_contains "DEVICE_PACKAGES := kmod-mt7915e kmod-mt7981-firmware mt7981-wo-firmware"
check_block_contains "UBINIZE_OPTS := -E 5"
check_block_contains "BLOCKSIZE := 128k"
check_block_contains "PAGESIZE := 2048"
check_block_contains "KERNEL_IN_UBI := 1"
check_block_contains "UBOOTENV_IN_UBI := 1"
check_block_contains "IMAGES := sysupgrade.itb"
check_block_contains "KERNEL_INITRAMFS_SUFFIX := -recovery.itb"
check_block_contains "IMAGE/sysupgrade.itb :="
check_block_contains "ARTIFACTS := preloader.bin bl31-uboot.fip"
check_block_contains "ARTIFACT/initramfs-factory.ubi :="

if ! grep -Fq 'compatible = "xiaomi,mi-router-ax3000t-ubootmod", "mediatek,mt7981";' "$DTS"; then
  echo "ERROR: unexpected compatible string in $DTS" >&2
  exit 1
fi

if ! grep -Fq 'label = "ubi";' "$DTS" || ! grep -Fq 'reg = <0x600000 0x7000000>;' "$DTS"; then
  echo "ERROR: expected U-Boot Mod UBI partition layout (0x600000, size 0x7000000) not found in $DTS" >&2
  exit 1
fi

KERNEL_PATCHVER="$(sed -n 's/^KERNEL_PATCHVER:=//p' "$TARGET_MK")"
if [ -z "$KERNEL_PATCHVER" ]; then
  echo "ERROR: KERNEL_PATCHVER was not found in $TARGET_MK" >&2
  exit 1
fi

GENERIC_KERNEL="$SRC/target/linux/generic/kernel-${KERNEL_PATCHVER}"
KERNEL_VERSION="$KERNEL_PATCHVER"
if [ -f "$GENERIC_KERNEL" ]; then
  LINUX_VERSION_SUFFIX="$(awk -v k="LINUX_VERSION-${KERNEL_PATCHVER}" '$1 == k {print $3}' "$GENERIC_KERNEL")"
  if [ -z "$LINUX_VERSION_SUFFIX" ]; then
    echo "ERROR: LINUX_VERSION-${KERNEL_PATCHVER} was not found in $GENERIC_KERNEL" >&2
    exit 1
  fi
  KERNEL_VERSION="${KERNEL_PATCHVER}${LINUX_VERSION_SUFFIX}"
fi

echo "Verified ImmortalWrt AX3000T U-Boot Mod device definition:"
echo "  profile:        ${PROFILE}"
echo "  variant:        Xiaomi Mi Router AX3000T (OpenWrt U-Boot layout)"
echo "  kernel:         ${KERNEL_VERSION}"
echo "  UBI partition:  0x600000, size 0x7000000"
echo "  sysupgrade:     sysupgrade.itb"
echo "  recovery DTS:   mt7981b-${DTS_DEVICE}.dts"
