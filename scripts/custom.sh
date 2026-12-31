#!/usr/bin/env bash
#
# Customization hook run in the ImmortalWrt source directory before `make defconfig`.
#
# Optional inputs from this repository:
#   config/custom.config  - extra Kconfig lines appended to .config (last value wins)
#   files/                - rootfs overlay copied into immortalwrt/files/
#
# This script does not patch kernel, driver, DTS or source files.
#
# Usage (from the ImmortalWrt source directory):
#   bash /path/to/scripts/custom.sh

set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SOURCE_DIR="${1:-$PWD}"

if [ ! -d "$SOURCE_DIR" ]; then
  echo "ERROR: source directory not found: $SOURCE_DIR" >&2
  exit 1
fi

if [ ! -f "$SOURCE_DIR/.config" ]; then
  echo "ERROR: .config not found in $SOURCE_DIR; copy $REPO_ROOT/config/ax3000t.config first" >&2
  exit 1
fi

CUSTOM_CONFIG="$REPO_ROOT/config/custom.config"
if [ -f "$CUSTOM_CONFIG" ]; then
  echo "Applying optional config overlay: $CUSTOM_CONFIG"
  {
    echo ""
    echo "# --- start of config/custom.config ---"
    cat "$CUSTOM_CONFIG"
    echo "# --- end of config/custom.config ---"
  } >> "$SOURCE_DIR/.config"
fi

CUSTOM_FILES="$REPO_ROOT/files"
if [ -d "$CUSTOM_FILES" ]; then
  echo "Installing rootfs overlay from $CUSTOM_FILES into $SOURCE_DIR/files"
  mkdir -p "$SOURCE_DIR/files"
  cp -a "$CUSTOM_FILES/." "$SOURCE_DIR/files/"
  if [ -d "$SOURCE_DIR/files/etc/uci-defaults" ]; then
    find "$SOURCE_DIR/files/etc/uci-defaults" -type f -exec chmod 0755 {} +
  fi
fi

echo "Customization hook completed."
