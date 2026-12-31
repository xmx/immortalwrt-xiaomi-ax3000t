# Xiaomi AX3000T V1（U-Boot Mod）ImmortalWrt 自动编译

本项目通过 GitHub Actions 自动编译适用于 **Xiaomi Mi Router AX3000T 硬件 V1（MT7981B）且已经使用 OpenWrt U-Boot 分区布局（官方 profile 名为 `xiaomi_mi-router-ax3000t-ubootmod`）** 的 ImmortalWrt 固件。

> **重要：** 本项目只面向 AX3000T V1 的 **U-Boot Mod / OpenWrt U-Boot layout**，不是原厂分区（stock layout）固件。不要把本项目的镜像刷入原厂分区设备，也不要把原厂分区固件刷入 U-Boot Mod 设备。

## 1. 源码与设备验证结果

源码固定使用 ImmortalWrt 官方仓库，不切换第三方源码，不自动回退到其他分支。

| 项目 | 值 |
| --- | --- |
| 源码仓库 | <https://github.com/immortalwrt/immortalwrt> |
| 源码分支 | `openwrt-25.12` |
| 分支检查时间 | 2026-12-31（UTC） |
| 检查时分支最新提交 | `5743a9883e8ee24c1a9851c1bf32d02bbbe619a3`（ImmortalWrt v25.12.3） |
| 目标平台 | `mediatek/filogic`（MT7981B） |
| 设备 Profile | `xiaomi_mi-router-ax3000t-ubootmod` |
| 官方设备变体名 | `Xiaomi Mi Router AX3000T (OpenWrt U-Boot layout)` |
| 设备 DTS | `mt7981b-xiaomi-mi-router-ax3000t-ubootmod.dts` |
| 内核系列（检查时） | `6.12.122` |

已确认的官方设备定义（`target/linux/mediatek/image/filogic.mk`）：

- 设备包：`kmod-mt7915e`、`kmod-mt7981-firmware`、`mt7981-wo-firmware`
- NAND 参数：`UBINIZE_OPTS := -E 5`、`BLOCKSIZE := 128k`、`PAGESIZE := 2048`
- `KERNEL_IN_UBI := 1`、`UBOOTENV_IN_UBI := 1`
- 正常升级镜像：`IMAGES := sysupgrade.itb`
- Initramfs 镜像后缀：`KERNEL_INITRAMFS_SUFFIX := -recovery.itb`
- 设备定义还会生成 `preloader.bin`、`bl31-uboot.fip`，以及启用 initramfs 时的 `initramfs-factory.ubi`
- 分区布局（DTS）：`ubi` 分区起始 `0x600000`，大小 `0x7000000`

说明：官方源码中的叫法是 `OpenWrt U-Boot layout` / `ubootmod`，与通常所说的 “U-Boot Mod” 对应。本项目未发现分支不存在或设备定义缺失的情况。

> 上游 `openwrt-25.12` 是持续更新的分支，以上提交和内核版本是检查时的状态。每次编译都会重新克隆该分支，并在编译前用 `scripts/check-source.sh` 检查设备定义、镜像规则和分区布局是否仍符合预期；如发生变化，工作流会直接失败，要求人工确认，而不是自动改用其他分支。

## 2. 项目目录结构

```text
.
├── .github/
│   └── workflows/
│       └── build.yml                  # GitHub Actions 工作流
├── config/
│   └── ax3000t.config                 # 基础 .config（设备、镜像、基础软件包）
├── files/
│   └── etc/
│       └── uci-defaults/
│           └── 99-ax3000t-https       # 首次启动启用 uHTTPd HTTPS 监听
├── scripts/
│   ├── check-source.sh                # 校验设备定义、镜像规则、分区布局、内核
│   ├── check-config.sh                # 校验 make defconfig 后的最终配置
│   ├── custom.sh                      # 可选自定义配置/rootfs 覆盖钩子
│   └── collect-artifacts.sh           # 只收集 U-Boot Mod 固件，排除 stock 和 bootloader
├── README.md
├── LICENSE
└── .gitignore
```

## 3. 基础固件配置

基础配置位于 `config/ax3000t.config`，只使用 ImmortalWrt 官方源码树和 `feeds.conf.default` 中配置的官方 feeds（`packages`、`luci`、`routing`、`telephony`、`video`），没有添加第三方软件源。

### 3.1 明确启用/选择的项目

| 功能 | 配置 |
| --- | --- |
| 目标设备 | `CONFIG_TARGET_mediatek=y`、`CONFIG_TARGET_mediatek_filogic=y`、`CONFIG_TARGET_mediatek_filogic_DEVICE_xiaomi_mi-router-ax3000t-ubootmod=y` |
| 固件格式 | `CONFIG_TARGET_ROOTFS_SQUASHFS=y`、`CONFIG_TARGET_ROOTFS_INITRAMFS=y` |
| IPv4 / IPv6 | `CONFIG_IPV6=y`（IPv4 为系统基础能力） |
| SSH | `dropbear`（默认软件包，显式保留） |
| 防火墙 | `firewall4`、`nftables`（默认软件包） |
| DNS / DHCP / IPv6 RA | `dnsmasq-full`、`odhcp6c`、`odhcpd-ipv6only`（默认软件包） |
| LuCI | `luci`、`luci-app-firewall` |
| HTTPS 管理 | `luci-ssl-openssl`（依赖 `libustream-openssl`、`px5g-openssl`、`luci-light`、`luci-app-package-manager`） |
| 命令行工具 | `curl`（OpenSSL 后端）、`wget-ssl`、`ca-bundle`、`htop` |

为什么使用 `luci-ssl-openssl` 而不是 `luci-ssl`：filogic 目标的默认软件包已经包含 `libustream-openssl` 和 `wpad-openssl`，而 `luci-ssl` 依赖 mbedTLS 版 `libustream-mbedtls`，两者在源码中存在冲突。使用 `luci-ssl-openssl` 可以保持 OpenSSL 栈一致。

### 3.2 官方默认软件包（由 `make defconfig` 自动补齐）

除上面显式选择的项目外，官方目标默认还会包含：

- 基础系统：`base-files`、`dropbear`、`fstools`、`libc`、`libgcc`、`libustream-openssl`、`logd`、`mtd`、`netifd`、`uci`、`uclient-fetch`、`urandom-seed`、`urngd` 等
- 路由器默认：`dnsmasq-full`、`firewall4`、`nftables`、`kmod-nft-offload`、`odhcp6c`、`odhcpd-ipv6only`、`ppp`、`ppp-mod-pppoe`
- filogic 目标：`fitblk`、`kmod-crypto-hw-safexcel`、`wpad-openssl`、`uboot-envtools`、`bridger`
- ImmortalWrt 默认优化项：`block-mount`、`default-settings-chn`、`kmod-nf-nathelper`、`luci`
- AX3000T U-Boot Mod 设备包：`kmod-mt7915e`、`kmod-mt7981-firmware`、`mt7981-wo-firmware`

没有额外安装下载工具、代理工具、广告过滤或大型 LuCI 插件等非基础功能。

### 3.3 HTTPS 管理

`luci-ssl-openssl` 提供 HTTPS 所需的库和证书生成工具；根文件系统覆盖文件 `files/etc/uci-defaults/99-ax3000t-https` 会在设备首次启动时启用：

- `uhttpd.main.listen_https = 0.0.0.0:443`
- `uhttpd.main.listen_https = [::]:443`

证书由 `/etc/init.d/uhttpd` 在首次启动时通过 `px5g` 自动生成自签名证书。HTTP（80）和 HTTPS（443）都会保留，默认不强制跳转，避免证书生成异常时无法管理设备。

## 4. GitHub Actions 工作流说明

工作流文件：`.github/workflows/build.yml`

### 4.1 触发方式

- **手动触发**：Actions 页面选择 `Build ImmortalWrt AX3000T U-Boot Mod` → `Run workflow`
- **推送自动触发**：修改以下任一路径并推送到 GitHub 时自动编译：
  - `config/**`
  - `scripts/**`
  - `files/**`
  - `.github/workflows/build.yml`

### 4.2 构建流程

1. Ubuntu 24.04 Runner 上安装编译依赖
2. 检查 `immortalwrt/immortalwrt` 的 `openwrt-25.12` 分支是否存在
3. 浅克隆 ImmortalWrt 官方源码，记录实际 commit
4. 运行 `scripts/check-source.sh` 校验设备 Profile、DTS、镜像规则、分区布局和内核版本
5. 使用 `actions/cache` 缓存 `immortalwrt/dl`（按分支和源码 commit 区分，旧缓存只作为下载缓存使用，所有源码包仍会按 hash 校验）
6. 更新并安装官方 feeds：`./scripts/feeds update -a`、`./scripts/feeds install -a`
7. 复制 `config/ax3000t.config` 为 `.config`，执行 `scripts/custom.sh`，然后 `make defconfig`
8. 运行 `scripts/check-config.sh` 校验最终 `.config`（防止配置被意外改回 stock 或丢失基础功能）
9. `make download`（并行失败时单线程重试，仍失败则终止）
10. `make -j$(nproc) V=s` 编译；编译输出同时写入 `build.log`
11. 运行 `scripts/collect-artifacts.sh` 只收集 AX3000T U-Boot Mod 固件
12. 保存最终 `.config`、生成 `build-info.txt`（源码 commit、编译时间、内核版本）和 `SHA256SUMS`，并执行 `sha256sum -c` 自检
13. 上传 GitHub Actions Artifact
14. 如开启发布开关，则创建 GitHub Release
15. 任一步骤失败会立即终止；失败时尝试上传 `build.log` 和最终 `.config` 作为失败诊断 Artifact

### 4.3 Release 开关

默认 **不创建 Release**，只上传 Actions Artifact。

- **手动编译时发布**：`Run workflow` 时勾选 `Create a GitHub Release after a successful build`
- **推送编译时自动发布**：在仓库 `Settings → Secrets and variables → Actions → Variables` 添加仓库变量 `ENABLE_RELEASE`，值为 `true`

开启后：

- Release 标签格式：`ax3000t-ubootmod-YYYYMMDD-r<run_number>`（包含 UTC 日期和构建号）
- 自动创建 Release，上传固件、`SHA256SUMS`、`ax3000t.config`、`build-info.txt`
- Release Notes 自动生成，包含源码分支/commit、内核版本、文件说明和刷机警告
- 同一构建重跑时会更新（覆盖）已有 Release 资产，不重复创建标签

> 创建 Release 需要 `contents: write` 权限。如果仓库默认的 `GITHUB_TOKEN` 权限为只读，请在 `Settings → Actions → General → Workflow permissions` 中允许读写，或按组织策略配置。

## 5. 编译产物

Artifact 名称：`immortalwrt-ax3000t-ubootmod-r<run_number>`；Release 中为扁平的文件列表。

只收集 `xiaomi_mi-router-ax3000t-ubootmod` 相关镜像：

| 文件 | 说明 |
| --- | --- |
| `immortalwrt-mediatek-filogic-xiaomi_mi-router-ax3000t-ubootmod-squashfs-sysupgrade.itb`（实际文件名可能带版本前缀） | **日常升级使用**，U-Boot Mod 布局的 sysupgrade 镜像 |
| `*-initramfs-recovery.itb` | 设备定义生成的 recovery initramfs 镜像（因启用 `CONFIG_TARGET_ROOTFS_INITRAMFS=y`） |
| `*-initramfs-factory.ubi` | 设备定义在启用 initramfs 时生成的 factory initramfs UBI 镜像 |
| `SHA256SUMS` | 以上固件、最终配置和编译信息的 SHA256 校验文件 |
| `ax3000t.config` | 本次编译最终使用的 `.config` |
| `build-info.txt` | 源码 commit、分支、编译时间、内核版本、产物列表等 |

**明确排除：**

- 普通原厂布局（stock layout）镜像：不会收集，脚本中还有额外检查
- `preloader.bin`、`bl31-uboot.fip`：底层启动组件，**不会**作为普通升级固件上传或发布
- 其他设备或未识别的文件

## 6. 如何启动第一次编译

1. 将本项目推送到 GitHub（或 Fork 后使用自己的仓库）。
2. 确认仓库已启用 Actions。
3. 如果计划使用 Release 功能：在 `Settings → Actions → General → Workflow permissions` 中确认允许 `Read and write permissions`（或组织策略允许工作流申请 `contents: write`）。
4. 进入仓库 `Actions` 页面，选择 `Build ImmortalWrt AX3000T U-Boot Mod`。
5. 点击 `Run workflow`：
   - 首次建议**不勾选** `Create a GitHub Release`，先验证编译和产物；
   - 选择分支（通常是 `main`）后运行。
6. 也可以不手动触发：修改 `config/ax3000t.config` 并推送，工作流会自动运行。
7. 等待编译完成，在运行页面底部下载 Artifact；如果开启了 Release，也可在 Releases 页面下载。

首次编译时间取决于 GitHub Runner 性能和缓存状态，通常需要较长时间，请耐心等待。

## 7. 下载与升级说明

### 7.1 校验文件

下载后，将固件、`SHA256SUMS` 放在同一目录，执行：

```sh
sha256sum -c SHA256SUMS
```

确认全部为 `OK` 后再继续。

### 7.2 前置条件

- 设备必须是 **Xiaomi AX3000T 硬件 V1**
- 设备必须已经使用 **OpenWrt U-Boot 布局（U-Boot Mod）**
- 不要刷入原厂分区（stock layout）设备，也不要把原厂布局固件混用
- 建议先在 LuCI 或 SSH 中备份当前配置，并保留可恢复的刷机方式

### 7.3 日常升级（推荐）

使用 `*-squashfs-sysupgrade.itb`：

- LuCI：`系统 → 备份/升级 → 刷写固件`，选择 sysupgrade 镜像
- SSH：

```sh
scp immortalwrt-mediatek-filogic-xiaomi_mi-router-ax3000t-ubootmod-squashfs-sysupgrade.itb root@192.168.1.1:/tmp/
ssh root@192.168.1.1
sysupgrade -v /tmp/immortalwrt-mediatek-filogic-xiaomi_mi-router-ax3000t-ubootmod-squashfs-sysupgrade.itb
```

升级过程中不要断电，等待设备自动重启完成。是否保留配置请根据镜像兼容性自行决定。

### 7.4 Recovery / Initramfs 镜像

`*-initramfs-recovery.itb` 和 `*-initramfs-factory.ubi` 由设备定义生成，仅用于对应的 U-Boot Mod 恢复/initramfs 流程。具体使用方式请以 AX3000T OpenWrt U-Boot Mod 的官方说明和设备当前 U-Boot 环境为准，**不要把它们当作日常 sysupgrade 镜像随意刷写**。

### 7.5 禁止事项

- 不要刷写 `preloader.bin`、`bl31-uboot.fip` 等底层启动组件；本项目也不发布这些文件
- 不要在未确认设备分区布局的情况下刷写任何镜像
- 不要在不具备恢复手段时刷写 bootloader 或底层分区
- 本项目没有在真实设备上验证过固件，不能保证任何刷写操作绝对安全

## 8. 自定义配置

### 8.1 修改基础配置

直接编辑 `config/ax3000t.config` 并推送到 GitHub，即可触发自动编译。请保留：

- `CONFIG_TARGET_mediatek_filogic_DEVICE_xiaomi_mi-router-ax3000t-ubootmod=y`
- `CONFIG_TARGET_ROOTFS_SQUASHFS=y`
- `CONFIG_TARGET_ROOTFS_INITRAMFS=y`

不要在配置中启用 stock profile `xiaomi_mi-router-ax3000t`，也不要把 `luci-ssl`（mbedTLS）和 `libustream-openssl` 混用。

### 8.2 可选覆盖文件

`scripts/custom.sh` 支持两个可选的仓库内覆盖入口，不会修改内核、驱动、DTS 或源码补丁：

- `config/custom.config`：如果存在，会在 `make defconfig` 前追加到 `.config`（Kconfig 后出现的赋值覆盖前面的值）
- `files/`：如果存在，会复制到 `immortalwrt/files/` 作为根文件系统覆盖层；其中 `etc/uci-defaults/` 下的脚本会自动设置可执行权限

### 8.3 源码变化保护

`scripts/check-source.sh` 会检查：

- 分支存在性（工作流在克隆前检查）
- `Device/xiaomi_mi-router-ax3000t-ubootmod` 设备定义块是否存在，及其关键字段（DTS、设备包、NAND 参数、镜像规则、recovery 后缀、bootloader artifact 定义）
- DTS compatible 字符串与 UBI 分区布局（`0x600000` + `0x7000000`）
- 内核系列和版本

如果上游修改了这些内容，编译会失败并输出设备定义块，避免在未确认的情况下继续产出固件。此时应先对照上游源码分析变化，再决定是否调整本项目。

## 9. 检查与验证范围

已完成：

- 通过 GitHub API / 原始源码确认 `openwrt-25.12` 分支存在
- 确认 `xiaomi_mi-router-ax3000t-ubootmod` 设备定义、DTS、分区布局和镜像生成规则存在且内容符合预期
- 确认使用官方 feeds 和包名：`luci-ssl-openssl`、`curl`、`wget-ssl`、`ca-bundle`、`htop`、`px5g-openssl`、`libustream-openssl` 等
- 确认 `luci-ssl` 与 `libustream-openssl` 的冲突风险，选用 `luci-ssl-openssl`
- 使用 actionlint（含 shellcheck）对工作流做语法、表达式和 Shell 检查，并对所有 Shell 脚本执行 `bash -n` 与 shellcheck
- 使用模拟的源码/产物目录验证 `check-source.sh`、`check-config.sh`、`collect-artifacts.sh` 和 `custom.sh` 的执行逻辑

**未完成 / 尚未验证：**

- 当前工作环境为 Windows，未执行完整的 ImmortalWrt 编译；不能声称已经成功产出固件
- 未在 GitHub Actions 上实际运行过该项目，首次运行需要观察依赖安装、feeds、配置校验和编译是否全部通过
- `files/etc/uci-defaults/99-ax3000t-https` 仅在源码层面与 uHTTPd 启动逻辑对齐，未在设备上验证首次启动 HTTPS 自动启用
- 未在真实 AX3000T V1（U-Boot Mod）上刷写或验证镜像
- 上游 `openwrt-25.12` 分支随时可能更新，未来提交可能导致 `check-source.sh` 或 `check-config.sh` 报告变化，这是预期的保护行为

## 10. 主要风险提示

1. **分区布局错误风险**：本固件仅适用于 U-Boot Mod 布局；刷入 stock 布局设备会导致设备无法正常启动或变砖。
2. **启动组件风险**：`preloader.bin`、`bl31-uboot.fip` 不随 Release 发布，任何 bootloader 刷写都必须基于已验证的官方流程。
3. **上游源码变化风险**：项目固定分支但会自动拉取最新提交；源码变化可能导致编译失败，需查看失败日志和 `check-source.sh` 输出。
4. **GitHub Actions 权限风险**：开启 Release 需要 `contents: write` 权限，权限不足时 Release 步骤会失败，但不会生成虚假的 Release。
5. **设备未实测风险**：本项目交付的是可维护的自动编译工程，固件稳定性和刷机安全性仍需在真实设备上验证后再使用。
