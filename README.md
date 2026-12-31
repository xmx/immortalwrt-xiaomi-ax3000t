# Xiaomi AX3000T v1 ImmortalWrt 自动编译

本项目是一个面向小米 AX3000T 硬件 v1（MT7981B）的开源固件构建项目，通过 GitHub Actions 自动编译 ImmortalWrt 固件。

构建目标为 ImmortalWrt 官方 stock layout 设备 Profile `xiaomi_mi-router-ax3000t`，适配 hanwckf 多分区 U-Boot 的 `default` 布局（`ubi_kernel` + `ubi`）。项目不修改或写入 bootloader（BL2/FIP），仅生成系统固件。

## 适用环境与前置条件

| 项目 | 要求 |
| --- | --- |
| 设备型号 | Xiaomi Mi Router AX3000T 硬件 v1（MT7981B），国行 RD03 / 国际版 RD23 |
| Bootloader | hanwckf/bl-mt798x 多分区 U-Boot |
| U-Boot 布局 | 刷机时必须选择 `default` 布局（`ubi_kernel` + `ubi`） |
| 源码 | ImmortalWrt 官方 `openwrt-25.12` 分支 |
| 设备 Profile | `xiaomi_mi-router-ax3000t`（stock layout） |

以下环境**不适用**：

| 环境 | 是否适用 |
| --- | --- |
| hanwckf U-Boot 选择 `immortalwrt-112m` 或 `qwrt` 布局 | 不适用 |
| 已刷 OpenWrt 官方 U-Boot Mod（`ubootmod`） | 不适用，本项目不是 `.itb` 的 ubootmod 固件 |
| 国行 AX3000T v2（RD03v2，Qualcomm IPQ5018） | 不适用，硬件平台不同 |
| 原厂小米 U-Boot、尚未安装 hanwckf 多分区 U-Boot | 不适用于本项目的默认刷机流程 |

## 注意事项

- hanwckf U-Boot 中必须选择 **`default`** 布局，选择 `immortalwrt-112m` 或 `qwrt` 会导致固件无法正常启动
- 本项目固件不能与 OpenWrt 官方 `ubootmod` 镜像或 112m 布局固件混刷
- 本项目不生成也不发布 `preloader.bin`、`bl31-uboot.fip`；保留现有 hanwckf U-Boot 时不需要刷写 bootloader
- 默认管理地址为 `192.168.1.1`，用户名 `root`，初始密码为空；默认主题为 Argon
- 默认只启用 HTTP 80，不自动开启 HTTPS 443
- 刷机前应确认设备硬件版本并做好配置/分区备份，刷写过程中不要断电
- 本项目未在真实硬件上完成刷写验证，固件稳定性与刷机风险需使用者在设备上自行评估

## 1. 下载与校验

编译完成后，在 Actions 运行页面底部下载 Artifact。

Artifact 名称：`immortalwrt-ax3000t-stock-r<run_number>`

Artifact 使用 GitHub 默认保留时间（通常为 90 天）。如需调整，可在仓库 `Settings → Actions → General → Artifact and log retention` 中修改：公开仓库最多 90 天，私有仓库最高可设为 400 天。

下载后将 `SHA256SUMS` 和固件放在同一目录，执行：

```sh
sha256sum -c SHA256SUMS
```

确认全部为 `OK` 后再继续。

## 2. 刷机说明

### 2.1 首次刷入（hanwckf 多分区 U-Boot）

1. 路由器断电，按住 Reset 键后通电，进入 hanwckf U-Boot 网页（通常 `http://192.168.1.1`；电脑可设静态 IP，例如 `192.168.1.100`）
2. **分区布局选择 `default`**
3. 上传：

   ```text
   immortalwrt-mediatek-filogic-xiaomi_mi-router-ax3000t-squashfs-sysupgrade.bin
   ```

4. 开始升级并等待完成，期间不要断电
5. 重启后访问 `http://192.168.1.1`，确认：
   - 型号显示为 `Xiaomi Mi Router AX3000T`
   - `cat /proc/mtd` 显示 `ubi_kernel` + `ubi` 两个 UBI 分区（stock/default 布局）
   - `cat /sys/firmware/devicetree/base/compatible` 包含 `xiaomi,mi-router-ax3000t` 和 `mediatek,mt7981`

### 2.2 日常升级

仅使用 `*-squashfs-sysupgrade.bin`。

- LuCI：`系统 → 备份/升级 → 刷写固件`
- SSH：

```sh
scp immortalwrt-mediatek-filogic-xiaomi_mi-router-ax3000t-squashfs-sysupgrade.bin root@192.168.1.1:/tmp/
ssh root@192.168.1.1
sysupgrade -v /tmp/immortalwrt-mediatek-filogic-xiaomi_mi-router-ax3000t-squashfs-sysupgrade.bin
```

升级过程中不要断电。升级时需要保持 U-Boot 的 `default` 布局，不要切换到 `immortalwrt-112m` 或 `qwrt`。

### 2.3 三个固件文件说明

实际文件名可能带版本号前缀（取决于上游配置），以下按后缀说明：

| 文件 | 作用 | 使用场景 |
| --- | --- | --- |
| `*-squashfs-sysupgrade.bin` | 正式持久化系统镜像（OpenWrt sysupgrade tar） | **首次刷入正式系统、日常升级** |
| `*-initramfs-factory.ubi` | initramfs 的 factory UBI 镜像 | 需要临时 initramfs 时使用（如通过 `ubiformat` 写入 UBI 分区），不是日常系统 |
| `*-initramfs-kernel.bin` | initramfs kernel 镜像 | 临时启动/恢复等辅助场景，不是日常系统 |

产物中还包含：

- `SHA256SUMS`：校验文件
- `ax3000t.config`：本次实际编译使用的最终 `.config`
- `build-info.txt`：源码分支、commit、编译时间、内核版本等

**不包含：**

- OpenWrt 官方 U-Boot Mod（`ubootmod`）的 `.itb` 镜像
- `preloader.bin`、`bl31-uboot.fip`

### 2.4 U-Boot 布局说明

| hanwckf U-Boot 选项 | 含义 | 是否适用 |
| --- | --- | --- |
| `default` | stock 布局（`ubi_kernel` + `ubi`），支持 openwrt-stock / immortalwrt-stock | **必须选择** |
| `immortalwrt-112m` | hanwckf immortalwrt-mt798x 的 112m 布局 | 不适用 |
| `qwrt` | QWRT 布局 | 不适用 |

`default` 与 `immortalwrt-112m` 使用同一段 112 MiB NAND 区域，但分区结构不同：前者拆成 `ubi_kernel`（34 MiB）+ `ubi`（78 MiB），后者合并为单个 `ubi`（112 MiB）。两者固件不能互刷。

## 3. 默认设置与内置功能

### 3.1 默认网络与登录

| 项目 | 默认值 |
| --- | --- |
| LAN / LuCI 地址 | `192.168.1.1` |
| 用户名 | `root` |
| 密码 | 空（首次登录后设置） |
| 主机名 | `ImmortalWrt` |
| Web 服务 | uHTTPd，默认只监听 HTTP 80，不自动开启 HTTPS 443 |

本项目不覆盖默认网络或密码配置。需要修改默认地址或密码时，可通过可选的 `files/` 根文件系统覆盖层实现。

### 3.2 LuCI 主题、Web 终端与 Wake-on-LAN

- 默认主题：**Argon**（`luci-theme-argon`），附带中文配置翻译 `luci-i18n-argon-config-zh-cn`
- 原 Bootstrap 主题保留，可在 LuCI 中切换
- Web 终端：`luci-app-ttyd` + `luci-i18n-ttyd-zh-cn`，基于 `ttyd`，使用 `root` 登录
- Wake-on-LAN：`luci-app-wol` + `luci-i18n-wol-zh-cn`，提供 LuCI 图形界面，依赖 `etherwake`，用于唤醒局域网内支持 WoL 的设备
- 建议设置 root 密码后再使用 Web 终端

### 3.3 HomeProxy 代理

已加入官方 luci feed 的 HomeProxy（基于 sing-box）：

```text
CONFIG_PACKAGE_luci-app-homeproxy=y
CONFIG_PACKAGE_luci-i18n-homeproxy-zh-cn=y
```

- 依赖 `sing-box`、`firewall4`、`kmod-nft-tproxy`、`ucode-mod-digest` 等，会由 `make defconfig` 自动补齐
- 提供完整 LuCI 图形界面：节点/订阅管理、代理模式、分流、DNS、状态日志
- 支持 Shadowsocks（AEAD / SS2022）、VLESS、VMess、Trojan、Hysteria2、TUIC 等 sing-box 支持的协议
- 订阅支持 sing-box 订阅、Base64 通用分享链接、SIP008；**不支持直接解析 Clash YAML 订阅**
- 服务商面板选择 `SingBox` 格式订阅链接，填入 HomeProxy 的订阅设置即可
- 不要同时启用 OpenClash/PassWall 等其他代理插件；`default` 布局可用空间有限，加入代理组件后需注意固件/overlay 空间

### 3.4 Cloudflared（Cloudflare Tunnel）

已加入官方 feeds 的 Cloudflare Tunnel 客户端和 LuCI 插件：

```text
CONFIG_PACKAGE_cloudflared=y
CONFIG_PACKAGE_luci-app-cloudflared=y
CONFIG_PACKAGE_luci-i18n-cloudflared-zh-cn=y
```

- 用于通过 Cloudflare Tunnel / Zero Trust 暴露内网服务，不需要公网 IP 和路由器端口转发
- 依赖 `cloudflared`、`ca-bundle`，主程序是 Go 二进制，占用空间较大
- 在 LuCI 的 Cloudflared 页面配置 Tunnel token 或配置文件，并设置需要映射的本地服务地址
- 需要 Cloudflare 账号和已接入 Cloudflare 的域名；Tunnel 的域名解析在 Cloudflare 侧管理
- 与 HomeProxy 同时启用时注意 DNS 和防火墙流量走向，避免把管理流量误代理
- 当前 `default` 布局空间有限，同时内置 HomeProxy + Cloudflared 会让固件明显变大，编译后需检查实际镜像大小和 overlay 空间

### 3.5 基础软件包

配置位于 `config/ax3000t.config`，仅使用官方源码和官方 feeds：

| 功能 | 软件包 / 配置 |
| --- | --- |
| 目标设备 | `CONFIG_TARGET_mediatek_filogic_DEVICE_xiaomi_mi-router-ax3000t=y` |
| 固件格式 | squashfs + initramfs |
| IPv4 / IPv6 | `CONFIG_IPV6=y`、`odhcp6c`、`odhcpd-ipv6only` |
| SSH | `dropbear` |
| 防火墙 | `firewall4`、`nftables` |
| DNS / DHCP | `dnsmasq-full` |
| LuCI | `luci`、`luci-app-firewall`、`luci-theme-argon`、`luci-app-ttyd`、`luci-app-wol` |
| 代理 | `luci-app-homeproxy`（基于 sing-box，图形化界面） |
| 内网穿透 | `cloudflared` + `luci-app-cloudflared`（Cloudflare Tunnel） |
| HTTPS 能力 | `luci-ssl-openssl`（提供库和证书工具，默认不开启 443） |
| 命令行工具 | `curl`（OpenSSL 后端）、`wget-ssl`、`ca-bundle`、`htop` |

官方目标默认还会带入 `base-files`、`fitblk`、`kmod-crypto-hw-safexcel`、`wpad-openssl`、`uboot-envtools`、`bridger`、`block-mount`、`default-settings-chn`、`kmod-mt7915e`、`kmod-mt7981-firmware`、`mt7981-wo-firmware` 等。

项目没有添加第三方软件源，也没有安装下载/代理/广告过滤等额外插件。

## 4. 常见问题

### Q：应该下载哪个文件刷机？
首次刷入和日常升级都使用 `*-squashfs-sysupgrade.bin`。两个 `initramfs-*` 文件不是日常系统镜像。

### Q：U-Boot 里只有 default / immortalwrt-112m / qwrt，应该选哪个？
选择 **`default`**。另外两个布局与本项目固件不匹配。

### Q：刷机后 U-Boot 会变吗？
不会。本项目不写入 BL2/FIP，现有 hanwckf U-Boot 保持不变。

### Q：可以使用 OpenWrt 官方的 ubootmod 固件吗？
不能混用。本项目生成的是 stock/default 布局固件，不是 `.itb` 的 ubootmod 固件。

### Q：AX3000T v2 可以用吗？
不可以。国行 v2（RD03v2）是 Qualcomm IPQ5018 平台，本项目只适用于 MT7981B 的 v1（RD03/RD23）。

### Q：新批次 AN8855 交换芯片 / FORESEE NAND 可以用吗？
当前 `openwrt-25.12` 源码的设备树已包含 AN8855 支持；但本项目没有在真实新批次硬件上验证过，刷前需要确认设备版本并保留恢复手段。

### Q：HTTPS 为什么默认没开？
默认只开启 HTTP 80，便于家用管理。`luci-ssl-openssl` 已安装，需要时可在 LuCI 或 `/etc/config/uhttpd` 中自行启用 443。

### Q：如何修改默认 IP / 密码？
默认值保持不变。需要自定义时，可在仓库添加 `files/` 覆盖层，例如 `files/etc/uci-defaults/99-custom-defaults`，由 `scripts/custom.sh` 在编译时复制到 `immortalwrt/files/`。

### Q：镜像文件名是固定写死的吗？
不是。文件名由 OpenWrt/ImmortalWrt 构建系统按约定生成，可能带版本号前缀；`scripts/collect-artifacts.sh` 使用通配规则按后缀识别并收集。

## 5. 项目维护说明

### 5.1 目录结构

```text
.
├── .github/workflows/build.yml        # GitHub Actions 工作流
├── config/ax3000t.config              # 基础 .config
├── scripts/
│   ├── custom.sh                      # 可选 config/custom.config 和 files/ 覆盖钩子
│   └── collect-artifacts.sh           # 只收集 stock 固件，排除 ubootmod/bootloader
├── README.md
├── LICENSE
└── .gitignore
```

### 5.2 工作流流程

1. 安装 Ubuntu 编译依赖
2. 浅克隆 `immortalwrt/immortalwrt` 的 `openwrt-25.12` 分支
3. 缓存 `immortalwrt/dl`（按分支和源码 commit 区分，仅下载缓存，不缓存构建产物/配置）
4. 更新并安装官方 feeds
5. 加载 `config/ax3000t.config`，执行 `scripts/custom.sh`，然后 `make defconfig`
6. `make download`
7. `make -j$(nproc) V=s` 编译，日志写入 `build.log`
8. 收集固件、保存最终 `.config`、生成 `build-info.txt` 和 `SHA256SUMS`
9. 上传 Artifact（使用 GitHub 默认保留时间）
10. 任一步骤失败立即终止；失败时尝试上传 `build.log`、最终 `.config` 等诊断文件

### 5.3 自定义配置

- 直接修改 `config/ax3000t.config` 并推送即可触发编译。需保留：
  - `CONFIG_TARGET_mediatek_filogic_DEVICE_xiaomi_mi-router-ax3000t=y`
  - `CONFIG_TARGET_ROOTFS_SQUASHFS=y`
  - `CONFIG_TARGET_ROOTFS_INITRAMFS=y`
- 可选的 `config/custom.config`：如果存在，会在 `make defconfig` 前追加到 `.config`
- 可选的 `files/`：如果存在，会复制到 `immortalwrt/files/` 作为根文件系统覆盖层

## 6. 源码与验证信息

| 项目 | 值 |
| --- | --- |
| 源码仓库 | <https://github.com/immortalwrt/immortalwrt> |
| 源码分支 | `openwrt-25.12` |
| 分支检查时间 | 2026-12-31（UTC） |
| 检查时分支提交 | `5743a9883e8ee24c1a9851c1bf32d02bbbe619a3`（ImmortalWrt v25.12.3） |
| 目标平台 | `mediatek/filogic`（MT7981B） |
| 设备 Profile | `xiaomi_mi-router-ax3000t` |
| 官方设备变体名 | `Xiaomi Mi Router AX3000T (stock layout)` |
| 设备 DTS | `mt7981b-xiaomi-mi-router-ax3000t.dts` |
| 内核系列（检查时） | `6.12.122` |

- 该 stock layout 的 `ubi_kernel` + `ubi` 分区与 hanwckf 多分区 U-Boot `mt7981-ax3000t.dts` 中 `default` 布局一致；hanwckf U-Boot 源码也标注该布局用于 openwrt-stock / immortalwrt-stock 固件
- 镜像命名由 OpenWrt/ImmortalWrt 构建系统按约定生成，本项目不改名，只按规则收集；实际文件名可能带版本号前缀

### 已验证与未验证

已完成：

- 核对 `openwrt-25.12` 分支、stock layout 设备定义、DTS、NMBM、分区布局、镜像规则、内核版本
- 对照 hanwckf 多分区 U-Boot 的 `default` 布局分区表
- 确认官方 feeds 中的包名：`luci-ssl-openssl`、`luci-theme-argon`、`luci-app-ttyd`、`curl`、`wget-ssl`、`ca-bundle`、`htop` 等
- actionlint + shellcheck、`bash -n`、模拟目录验证脚本逻辑

尚未验证：

- 之前的 `ubootmod` 版本曾在 GitHub Actions 实际编译通过；改为 stock layout 后新的工作流尚未实际运行，首次运行需要确认依赖安装、编译和 stock 镜像产物正常
- 未在真实 AX3000T v1 + hanwckf 多分区 U-Boot 设备上刷写验证
- 未验证 AN8855 交换芯片 / FORESEE NAND 新批次的实际硬件兼容性

## 7. 风险提示

1. **布局选择错误**：hanwckf U-Boot 必须选择 `default`，选择 `immortalwrt-112m` 或 `qwrt` 后刷本项目固件无法正常启动
2. **镜像类型混用**：本项目的 `squashfs-sysupgrade.bin` 不是 `ubootmod` 的 `.itb`，也不是 112m 固件，不能互刷
3. **硬件版本**：国行 v2（RD03v2，Qualcomm IPQ5018）完全不适用
4. **上游源码变化**：项目固定分支但会拉取最新提交，设备定义或镜像规则变化可能导致编译失败或产物变化，首次使用新提交后应检查构建结果
5. **设备未实测**：本项目是可维护的自动编译工程，刷机前应自行备份并保留恢复手段
