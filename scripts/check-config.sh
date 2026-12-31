#!/usr/bin/env bash
#
# Validate the final .config after `make defconfig`.
#
# Usage: scripts/check-config.sh <.config>

set -euo pipefail

CONFIG="${1:-.config}"

if [ ! -f "$CONFIG" ]; then
  echo "ERROR: config file not found: $CONFIG" >&2
  exit 1
fi

require_symbol() {
  local symbol="$1"
  if ! grep -qx "$symbol" "$CONFIG"; then
    echo "ERROR: required config symbol is missing or not enabled: ${symbol}" >&2
    exit 1
  fi
}

forbid_symbol() {
  local symbol="$1"
  if grep -qx "$symbol" "$CONFIG"; then
    echo "ERROR: forbidden config symbol is enabled: ${symbol}" >&2
    exit 1
  fi
}

# Target and exact device profile (stock layout for hanwckf U-Boot default layout).
require_symbol 'CONFIG_TARGET_mediatek=y'
require_symbol 'CONFIG_TARGET_mediatek_filogic=y'
require_symbol 'CONFIG_TARGET_mediatek_filogic_DEVICE_xiaomi_mi-router-ax3000t=y'
forbid_symbol 'CONFIG_TARGET_mediatek_filogic_DEVICE_xiaomi_mi-router-ax3000t-ubootmod=y'

# Images.
require_symbol 'CONFIG_TARGET_ROOTFS_SQUASHFS=y'
require_symbol 'CONFIG_TARGET_ROOTFS_INITRAMFS=y'

# Networking, SSH, firewall and DNS.
require_symbol 'CONFIG_IPV6=y'
require_symbol 'CONFIG_PACKAGE_dropbear=y'
require_symbol 'CONFIG_PACKAGE_firewall4=y'
require_symbol 'CONFIG_PACKAGE_dnsmasq-full=y'
require_symbol 'CONFIG_PACKAGE_odhcp6c=y'
require_symbol 'CONFIG_PACKAGE_odhcpd-ipv6only=y'

# LuCI and HTTPS with consistent OpenSSL stack.
require_symbol 'CONFIG_PACKAGE_luci=y'
require_symbol 'CONFIG_PACKAGE_luci-ssl-openssl=y'
require_symbol 'CONFIG_PACKAGE_luci-app-firewall=y'
require_symbol 'CONFIG_PACKAGE_luci-theme-argon=y'
require_symbol 'CONFIG_PACKAGE_luci-i18n-argon-config-zh-cn=y'
require_symbol 'CONFIG_PACKAGE_luci-app-ttyd=y'
require_symbol 'CONFIG_PACKAGE_luci-i18n-ttyd-zh-cn=y'
require_symbol 'CONFIG_PACKAGE_uhttpd=y'
require_symbol 'CONFIG_PACKAGE_px5g-openssl=y'
require_symbol 'CONFIG_PACKAGE_libustream-openssl=y'

# Requested utilities.
require_symbol 'CONFIG_PACKAGE_curl=y'
require_symbol 'CONFIG_PACKAGE_libcurl=y'
require_symbol 'CONFIG_LIBCURL_OPENSSL=y'
require_symbol 'CONFIG_PACKAGE_wget-ssl=y'
require_symbol 'CONFIG_PACKAGE_ca-bundle=y'
require_symbol 'CONFIG_PACKAGE_htop=y'

# Device-specific WiFi / target defaults required by the profile.
require_symbol 'CONFIG_PACKAGE_kmod-mt7915e=y'
require_symbol 'CONFIG_PACKAGE_kmod-mt7981-firmware=y'
require_symbol 'CONFIG_PACKAGE_mt7981-wo-firmware=y'
require_symbol 'CONFIG_PACKAGE_wpad-openssl=y'

echo "Final .config validation passed: $CONFIG"
