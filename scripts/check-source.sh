#!/usr/bin/env bash
#
# Validate that the checked-out ImmortalWrt source still contains the expected
# Xiaomi Mi Router AX3000T v1 stock-layout device definition and partition layout.
#
# The stock layout matches the `default` layout of hanwckf multi-layout U-Boot:
#   ubi_kernel @ 0x600000  size 0x2200000
#   ubi        @ 0x2800000 size 0x4e00000
#
# Usage: scripts/check-source.sh <immortalwrt-source-dir>

set -euo pipefail

if [ "$#" -ne 1 ]; then
  echo "Usage: $0 <immortalwrt-source-dir>" >&2
  exit 2
fi

SRC="$1"
PROFILE="xiaomi_mi-router-ax3000t"
DTS_DEVICE="xiaomi-mi-router-ax3000t"
FILOGIC_MK="$SRC/target/linux/mediatek/image/filogic.mk"
DTS="$SRC/target/linux/mediatek/dts/mt7981b-${DTS_DEVICE}.dts"
DTSI="$SRC/target/linux/mediatek/dts/mt7981b-${DTS_DEVICE}.dtsi"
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
check_block_contains "DEVICE_VARIANT := (stock layout)"
check_block_contains "DEVICE_DTS := mt7981b-${DTS_DEVICE}"
check_block_contains "DEVICE_PACKAGES := kmod-mt7915e kmod-mt7981-firmware mt7981-wo-firmware"
check_block_contains "UBINIZE_OPTS := -E 5"
check_block_contains "BLOCKSIZE := 128k"
check_block_contains "PAGESIZE := 2048"
check_block_contains "IMAGE/sysupgrade.bin := sysupgrade-tar | append-metadata"
check_block_contains "ARTIFACTS := initramfs-factory.ubi"
check_block_contains "ARTIFACT/initramfs-factory.ubi := append-image-stage initramfs-kernel.bin | ubinize-kernel"

if ! grep -Fq 'compatible = "xiaomi,mi-router-ax3000t", "mediatek,mt7981";' "$DTS"; then
  echo "ERROR: unexpected compatible string in $DTS" >&2
  exit 1
fi

if ! grep -Fq 'mediatek,nmbm;' "$DTS"; then
  echo "ERROR: expected NMBM configuration not found in $DTS" >&2
  exit 1
fi

if ! grep -Fq 'label = "ubi_kernel";' "$DTS" || ! grep -Fq 'reg = <0x600000 0x2200000>;' "$DTS"; then
  echo "ERROR: expected stock ubi_kernel partition (0x600000, size 0x2200000) not found in $DTS" >&2
  exit 1
fi

if ! grep -Fq 'label = "ubi";' "$DTS" || ! grep -Fq 'reg = <0x2800000 0x4e00000>;' "$DTS"; then
  echo "ERROR: expected stock ubi partition (0x2800000, size 0x4e00000) not found in $DTS" >&2
  exit 1
fi

KERNEL_PATCHVER="$(sed -n 's/^KERNEL_PATCHVER:=//p' "$TARGET_MK")"
if [ -z "$KERNEL_PATCHVER" ]; then
  echo "ERROR: KERNEL_PATCHVER was not found in $TARGET_MK" >&2
  exit 1
fi

GENERIC_KERNEL="$SRC/target/linux/generic/kernel-${KERNEL_PATCHVER}"
if [ ! -f "$GENERIC_KERNEL" ]; then
  echo "ERROR: kernel version file is missing: $GENERIC_KERNEL" >&2
  exit 1
fi
LINUX_VERSION_SUFFIX="$(awk -v k="LINUX_VERSION-${KERNEL_PATCHVER}" '$1 == k {print $3}' "$GENERIC_KERNEL")"
if [ -z "$LINUX_VERSION_SUFFIX" ]; then
  echo "ERROR: LINUX_VERSION-${KERNEL_PATCHVER} was not found in $GENERIC_KERNEL" >&2
  exit 1
fi
KERNEL_VERSION="${KERNEL_PATCHVER}${LINUX_VERSION_SUFFIX}"

echo "Verified ImmortalWrt AX3000T stock-layout device definition:"
echo "  profile:        ${PROFILE}"
echo "  variant:        Xiaomi Mi Router AX3000T (stock layout)"
echo "  kernel:         ${KERNEL_VERSION}"
echo "  ubi_kernel:     0x600000, size 0x2200000"
echo "  ubi:            0x2800000, size 0x4e00000"
echo "  sysupgrade:     sysupgrade.bin (sysupgrade-tar)"
echo "  initramfs:      initramfs-factory.ubi (+ initramfs-kernel.bin)"
