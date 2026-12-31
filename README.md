# Xiaomi AX3000T V1（hanwckf U-Boot / default 布局）ImmortalWrt 自动编译

用 GitHub Actions 自动编译适用于 **Xiaomi Mi Router AX3000T 硬件 V1（MT7981B）** 的 ImmortalWrt 固件。

本项目**不更换你路由器里的 hanwckf 多分区 U-Boot**，只生成与它 **`default` 布局**匹配的 stock layout 固件。

> **刷机前必须确认：**
> - 在 hanwckf U-Boot 网页里，分区布局必须选 **`default`**，不要选 `immortalwrt-112m` 或 `qwrt`
> - 只适用于 MT7981B 的 AX3000T v1（国行 RD03 / 国际版 RD23）；**国行 v2（RD03v2，Qualcomm IPQ5018）不能用**
> - 本项目不是 OpenWrt 官方 U-Boot Mod（`ubootmod`）固件，两者不能混刷
> - 默认无线/有线管理地址是 `192.168.1.1`，用户名 `root`，初始密码为空；默认主题是 Argon

## 先看这里：我的设备能不能用？

| 你的情况 | 能否使用本项目 |
| --- | --- |
| AX3000T v1（RD03 / RD23，MT7981B）+ hanwckf 多分区 U-Boot，选 `default` | 可以 |
| AX3000T v1 + hanwckf U-Boot，选 `immortalwrt-112m` 或 `qwrt` | 不可以，本项目不是 112m/QWRT 布局 |
| 已经刷了 OpenWrt 官方 U-Boot Mod（`ubootmod`） | 不可以，本项目不是 `ubootmod` 固件 |
| 国行 AX3000T v2（RD03v2，Qualcomm IPQ5018） | 不可以，硬件平台不同 |
| 原厂小米 U-Boot，还没有刷 hanwckf 多分区 U-Boot | 不可以，本项目假设 hanwckf U-Boot 已存在 |

## 最快上手

1. 把本项目推送到 GitHub（或 Fork 到自己的仓库）
2. 进入仓库 `Actions`，选择 `Build ImmortalWrt AX3000T (Stock Layout / hanwckf U-Boot)`，点击 `Run workflow`
3. 等待编译完成，下载 Artifact：`immortalwrt-ax3000t-stock-r<运行编号>`
4. 进入路由器 hanwckf U-Boot 网页（`192.168.1.1`），分区布局选 **`default`**
5. 上传并刷入 `immortalwrt-mediatek-filogic-xiaomi_mi-router-ax3000t-squashfs-sysupgrade.bin`
6. 重启后访问 `http://192.168.1.1`，用户名 `root`，初始密码为空

之后日常升级也只用 `squashfs-sysupgrade.bin`。

## 1. 第一次编译

### 1.1 触发编译

工作流支持两种触发方式：

- **手动触发**：`Actions` → `Build ImmortalWrt AX3000T (Stock Layout / hanwckf U-Boot)` → `Run workflow`
- **推送自动触发**：修改 `config/**`、`scripts/**`、`files/**` 或 `.github/workflows/build.yml` 后推送

首次建议手动触发，并且**不要勾选** `Create a GitHub Release`，先确认编译和产物正常。

### 1.2 开启自动发布 Release（可选）

默认只上传 Actions Artifact，不创建 Release。

如果希望成功后自动发布 GitHub Release，可以任选一种方式：

- 手动触发时勾选 `Create a GitHub Release after a successful build`
- 在仓库 `Settings → Secrets and variables → Actions → Variables` 添加变量 `ENABLE_RELEASE=true`，之后推送触发也会自动发布

开启后：

- Release 标签格式：`ax3000t-stock-YYYYMMDD-r<run_number>`
- 上传固件、`SHA256SUMS`、`ax3000t.config`、`build-info.txt`
- Release Notes 自动生成

> 创建 Release 需要 `contents: write` 权限。如仓库默认 token 只读，请在 `Settings → Actions → General → Workflow permissions` 中允许读写。

### 1.3 编译时间

首次从源码完整编译一般需要较长时间（通常约 1.5～3 小时，取决于 GitHub Runner 性能和网络）；后续命中下载缓存会快一些。工作流超时设置为 360 分钟。

## 2. 下载与校验

编译完成后，在 Actions 运行页面底部下载 Artifact；如果开启了 Release，也可在 Releases 页面下载。

Artifact 名称：`immortalwrt-ax3000t-stock-r<run_number>`

下载后把 `SHA256SUMS` 和固件放在同一目录，执行：

```sh
sha256sum -c SHA256SUMS
```

确认全部为 `OK` 后再继续。

## 3. 刷机说明

### 3.1 首次刷入（hanwckf 多分区 U-Boot）

1. 路由器断电，按住 Reset 键后通电，进入 hanwckf U-Boot 网页（通常 `http://192.168.1.1`；电脑可设静态 IP，例如 `192.168.1.100`）
2. **分区布局选择 `default`**
3. 上传：

   ```text
   immortalwrt-mediatek-filogic-xiaomi_mi-router-ax3000t-squashfs-sysupgrade.bin
   ```

4. 开始升级，等待完成，期间不要断电
5. 重启后访问 `http://192.168.1.1`，确认：
   - 型号显示为 `Xiaomi Mi Router AX3000T`
   - `cat /proc/mtd` 显示 `ubi_kernel` + `ubi` 两个 UBI 分区（stock/default 布局）
   - `cat /sys/firmware/devicetree/base/compatible` 包含 `xiaomi,mi-router-ax3000t` 和 `mediatek,mt7981`

### 3.2 日常升级

只使用 `*-squashfs-sysupgrade.bin`。

- LuCI：`系统 → 备份/升级 → 刷写固件`
- SSH：

```sh
scp immortalwrt-mediatek-filogic-xiaomi_mi-router-ax3000t-squashfs-sysupgrade.bin root@192.168.1.1:/tmp/
ssh root@192.168.1.1
sysupgrade -v /tmp/immortalwrt-mediatek-filogic-xiaomi_mi-router-ax3000t-squashfs-sysupgrade.bin
```

升级过程中不要断电。不要为了升级去把 U-Boot 布局切成 `immortalwrt-112m` 或 `qwrt`。

### 3.3 三个固件文件分别是干什么的

实际文件名可能带版本号前缀（取决于上游配置），以下按后缀说明：

| 文件 | 作用 | 什么时候用 |
| --- | --- | --- |
| `*-squashfs-sysupgrade.bin` | 正式持久化系统镜像（OpenWrt sysupgrade tar） | **首次刷入正式系统、日常升级都用它** |
| `*-initramfs-factory.ubi` | initramfs 的 factory UBI 镜像 | 需要临时 initramfs 时使用（例如通过 `ubiformat` 写入 UBI 分区），不是日常系统 |
| `*-initramfs-kernel.bin` | initramfs kernel 镜像 | 临时启动/恢复等辅助场景，不是日常系统 |

另外产物里还有：

- `SHA256SUMS`：校验文件
- `ax3000t.config`：本次实际编译使用的最终 `.config`
- `build-info.txt`：源码分支、commit、编译时间、内核版本等

**不会包含：**

- OpenWrt 官方 U-Boot Mod（`ubootmod`）的 `.itb` 镜像
- `preloader.bin`、`bl31-uboot.fip`（保留现有 hanwckf U-Boot 时不需要）

### 3.4 千万不要选的 U-Boot 布局

| hanwckf U-Boot 选项 | 含义 | 是否适用 |
| --- | --- | --- |
| `default` | stock 布局（`ubi_kernel` + `ubi`），支持 openwrt-stock / immortalwrt-stock | **必须选这个** |
| `immortalwrt-112m` | hanwckf immortalwrt-mt798x 的 112m 布局 | 不适用 |
| `qwrt` | QWRT 布局 | 不适用 |

选错布局后刷本项目固件无法正常启动；如果误选，重新进入 U-Boot 选回 `default` 再刷。

## 4. 默认设置与已内置功能

### 4.1 默认网络与登录

| 项目 | 默认值 |
| --- | --- |
| LAN / LuCI 地址 | `192.168.1.1` |
| 用户名 | `root` |
| 密码 | 空（首次登录后自行设置） |
| 主机名 | `ImmortalWrt` |
| Web 服务 | uHTTPd，默认只监听 HTTP 80，不自动开启 HTTPS 443 |

本项目没有覆盖默认网络或密码配置。需要改默认地址或默认密码时，可以通过可选 `files/` 根文件系统覆盖层实现。

### 4.2 LuCI 主题

默认安装官方 luci feed 中的 **Argon** 主题：

- `luci-theme-argon`：首次启动自动设为默认主题
- `luci-i18n-argon-config-zh-cn`：Argon 配置页中文翻译

原 Bootstrap 主题保留，可在 LuCI 中切换。

### 4.3 基础软件包

配置位于 `config/ax3000t.config`，只使用官方源码和官方 feeds：

| 功能 | 软件包 / 配置 |
| --- | --- |
| 目标设备 | `CONFIG_TARGET_mediatek_filogic_DEVICE_xiaomi_mi-router-ax3000t=y` |
| 固件格式 | squashfs + initramfs |
| IPv4 / IPv6 | `CONFIG_IPV6=y`、`odhcp6c`、`odhcpd-ipv6only` |
| SSH | `dropbear` |
| 防火墙 | `firewall4`、`nftables` |
| DNS / DHCP | `dnsmasq-full` |
| LuCI | `luci`、`luci-app-firewall`、`luci-theme-argon`、`luci-app-ttyd` |
| Web 终端 | `luci-app-ttyd` + `luci-i18n-ttyd-zh-cn`（基于 `ttyd`，在 LuCI 中使用命令行） |
| HTTPS 能力 | `luci-ssl-openssl`（提供库和证书工具，但默认不开启 443） |
| 命令行工具 | `curl`（OpenSSL 后端）、`wget-ssl`、`ca-bundle`、`htop` |

官方目标默认还会带入 `base-files`、`fitblk`、`kmod-crypto-hw-safexcel`、`wpad-openssl`、`uboot-envtools`、`bridger`、`block-mount`、`default-settings-chn`、`kmod-mt7915e`、`kmod-mt7981-firmware`、`mt7981-wo-firmware` 等。

Web 终端使用 `root` 账号登录；如果 root 尚未设置密码，建议先在 LuCI 中设置密码再使用 Web 终端。

没有添加第三方软件源，也没有安装下载/代理/广告过滤等额外插件。

## 5. 常见问题

### Q：我该下载哪个文件刷机？
日常和首次刷入都用 `*-squashfs-sysupgrade.bin`。两个 `initramfs-*` 文件不是日常系统镜像。

### Q：U-Boot 里只有 default / immortalwrt-112m / qwrt，选哪个？
选 **`default`**。另外两个布局和本项目固件不匹配。

### Q：刷了之后 U-Boot 会变吗？
不会。本项目不写入 BL2/FIP，现有 hanwckf U-Boot 保持不变。

### Q：能用 OpenWrt 官方的 ubootmod 固件吗？
不能。本项目生成的是 stock/default 布局固件，不是 `.itb` 的 ubootmod 固件。

### Q：我的 AX3000T 是 v2，可以用吗？
不可以。国行 v2（RD03v2）是 Qualcomm IPQ5018 平台，本项目只适用于 MT7981B 的 v1（RD03/RD23）。

### Q：新批次 AN8855 交换芯片 / FORESEE NAND 可以用吗？
当前 `openwrt-25.12` 源码的设备树已包含 AN8855 支持；但本项目没有在真实新批次硬件上验证过，刷前请确认设备版本并保留恢复手段。

### Q：HTTPS 为什么没开？
家用默认只开 HTTP 80 更方便。`luci-ssl-openssl` 已安装，需要时可在 LuCI 或 `/etc/config/uhttpd` 中自行启用 443。

### Q：怎么设置默认 IP / 密码？
默认值保持不变。需要自定义时，在仓库添加 `files/` 覆盖层，例如 `files/etc/uci-defaults/99-custom-defaults`，由 `scripts/custom.sh` 在编译时复制到 `immortalwrt/files/`。

## 6. 给维护者的说明

### 6.1 目录结构

```text
.
├── .github/workflows/build.yml        # GitHub Actions 工作流
├── config/ax3000t.config              # 基础 .config
├── scripts/
│   ├── check-source.sh                # 校验 stock 设备定义/分区/内核
│   ├── check-config.sh                # 校验 defconfig 后的最终 .config
│   ├── custom.sh                      # 可选 config/custom.config 和 files/ 覆盖钩子
│   └── collect-artifacts.sh           # 只收集 stock 固件，排除 ubootmod/bootloader
├── README.md
├── LICENSE
└── .gitignore
```

### 6.2 工作流做了什么

1. 安装 Ubuntu 编译依赖
2. 检查并浅克隆 `immortalwrt/immortalwrt` 的 `openwrt-25.12` 分支
3. 运行 `scripts/check-source.sh` 校验设备 Profile、DTS、NMBM、分区布局、镜像规则、内核版本
4. 缓存 `immortalwrt/dl`（按分支和源码 commit 区分，仅下载缓存，不缓存构建产物/配置）
5. 更新并安装官方 feeds
6. 加载 `config/ax3000t.config`，执行 `scripts/custom.sh`，然后 `make defconfig`
7. 运行 `scripts/check-config.sh` 校验最终配置
8. `make download`（并行失败时单线程重试）
9. `make -j$(nproc) V=s` 编译，日志写入 `build.log`
10. 收集固件、保存最终 `.config`、生成 `build-info.txt` 和 `SHA256SUMS` 并自检
11. 上传 Artifact；开启开关时创建 Release
12. 任一步骤失败立即终止；失败时尝试上传 `build.log`、最终 `.config` 等诊断文件

### 6.3 自定义配置

- 直接修改 `config/ax3000t.config` 并推送即可触发编译。请保留 `CONFIG_TARGET_mediatek_filogic_DEVICE_xiaomi_mi-router-ax3000t=y`、`CONFIG_TARGET_ROOTFS_SQUASHFS=y`、`CONFIG_TARGET_ROOTFS_INITRAMFS=y`
- 可选的 `config/custom.config`：如果存在，会在 `make defconfig` 前追加到 `.config`
- 可选的 `files/`：如果存在，会复制到 `immortalwrt/files/` 作为根文件系统覆盖层

### 6.4 源码变化保护

`scripts/check-source.sh` 会检查：

- 设备 Profile `xiaomi_mi-router-ax3000t` 是否存在
- 设备定义中的 DTS、设备包、NAND 参数、`sysupgrade.bin` 规则、`initramfs-factory.ubi` 规则
- DTS compatible、`mediatek,nmbm`、`ubi_kernel`（`0x600000` + `0x2200000`）与 `ubi`（`0x2800000` + `0x4e00000`）布局
- 内核版本

上游发生变化时工作流会直接失败并输出设备定义块，要求人工确认，而不是自动改用其他分支/布局。

## 7. 源码与验证信息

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
- 确认官方 feeds 中的包名：`luci-ssl-openssl`、`luci-theme-argon`、`curl`、`wget-ssl`、`ca-bundle`、`htop` 等
- actionlint + shellcheck、`bash -n`、模拟目录验证脚本逻辑

尚未验证：

- 之前的 `ubootmod` 版本曾在 GitHub Actions 实际编译通过；改为 stock layout 后新的工作流尚未实际运行，首次运行需要确认依赖安装、配置校验、编译和三个 stock 镜像产物正常
- 未在真实 AX3000T V1 + hanwckf U-Boot 设备上刷写验证
- 未验证 AN8855 交换芯片 / FORESEE NAND 新批次的实际硬件兼容性

## 8. 风险提示

1. **布局选错**：hanwckf U-Boot 必须选 `default`，选 `immortalwrt-112m` 或 `qwrt` 刷本项目固件无法正常启动
2. **镜像混用**：本项目的 `squashfs-sysupgrade.bin` 不是 `ubootmod` 的 `.itb`，也不是 112m 固件，不能互刷
3. **硬件版本**：国行 v2（RD03v2，Qualcomm IPQ5018）完全不适用
4. **上游源码变化**：项目固定分支但会拉取最新提交，变化时校验脚本会失败要求人工处理
5. **设备未实测**：本项目是可维护的自动编译工程，刷机前请自行备份并保留恢复手段
