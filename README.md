# 小米 3 移动版（pisces） · LineageOS 18.1

适用于 **NVIDIA Tegra 4（T114）的 Mi 3 TD**，基于 Android 11，非官方维护。高通版小米 3（`cancro`）的内核、固件和分区布局不同，**请勿混刷**。

- 安装系统请先看[分区和刷机](#分区和刷机)。本版本要求 4 GiB 的 `APP` 分区。
- 编译系统请准备下列四个仓库，再按[源码构建](#源码构建)应用平台补丁。
- 排查问题可先对照[功能与限制](#功能与限制)。旧版 CM 和 Android 9 的移植记录仅供查阅。

## 源码布局

四个仓库均使用 `lineage-18.1` 分支，放在 LineageOS 18.1 源码根目录下的对应位置。

| 源码路径 | 仓库 | 维护内容 |
| --- | --- | --- |
| `device/xiaomi/pisces` | [设备树](https://github.com/xiexgxgxgxg/android_device_xiaomi_pisces/tree/lineage-18.1) | 产品配置、启动脚本、资源覆盖、SELinux、平台补丁和分区工具 |
| `hardware/nvidia` | [硬件适配](https://github.com/xiexgxgxgxg/android_hardware_nvidia/tree/lineage-18.1) | 相机、音频、传感器、灯光、USB 和旧版二进制兼容库 |
| `kernel/xiaomi/pisces` | [内核](https://github.com/xiexgxgxgxg/android_kernel_xiaomi_pisces/tree/lineage-18.1) | Linux 3.4.113-xiecore-v2.0、Tegra 驱动与电源管理 |
| `vendor/xiaomi/pisces` | [专有文件](https://github.com/xiexgxgxgxg/android_vendor_xiaomi_pisces/tree/lineage-18.1) | MIUI 固件、图形与媒体库、相机及基带接口库 |

## 分区和刷机

**扩容和还原只要实际改变布局，都会清空双系统、缓存、用户数据和内置存储。** 先将本机 GPT 和需要保留的文件备份到电脑并校验，电量至少 50%，保持可靠供电。请使用适配 `pisces` 的 TWRP。切勿写入其他手机的 GPT。

1. 先在 TWRP 单独刷入只读检查包 `pisces-universal-check-ONLY.zip`，根据结果决定下一步。

   | 检查结果 | 下一步 |
   | --- | --- |
   | `READY` | 跳过扩容。检查文件系统和挂载情况，尤其是上次格式化中断过的设备。 |
   | `SPLIT`、`MERGED`、`LEGACY` | 可直接刷 `pisces-universal-expand-4GiB-WIPE.zip`，无须先还原。 |
   | 未识别、校验失败或异常退出 | 停止操作，保存 recovery 日志并核对分区表。 |

2. 如需改变布局，从 `/tmp` 或 USB OTG 单独安装一个 `WIPE` 包，勿排队刷入 ROM。显示 `DONE` 后**手动重启到 TWRP**，重新检查布局和挂载。扩容后 `APP` 为 4096 MiB、`AP1` 为 8 MiB、`CAC` 为 384 MiB，余下空间并入 `UDA`。
3. 确认扩容布局和文件系统正常后，单独刷入完整 ROM，使 `boot` 与 `system` 保持配套。需要 Google 服务或 root 时可再分别刷入对应模块。测试用过 TWRP 3.7.0_9-2、BiTGApps Android 11 **ARM 32 位** CORE 和 Magisk 31.1。ROM 不内置这两个模块。
4. 启动后默认使用实体导航键。需要屏幕导航栏时，在设置的「按键」中打开「启用屏幕上的导航栏」。

**回到原厂布局**时才使用 `pisces-universal-restore-stock-28-WIPE.zip`。它重建 28 个分区并分开 `UDA` 和 `STO`，不会恢复 MIUI、个人文件或曾经使用的自定义布局。还原后不能直接刷本 ROM。

16 GB 真机已做两轮还原和扩容，复核了主备 GPT、挂载及 MTP 传输。64 GB 仅通过模拟布局测试。详见[分区工具说明](tools/layout/README.md)。通用包按本机 GPT 检查，不绑定序列号。请勿分发旧脚本 `tools/make_layout_zips.py` 生成的专用包。

## 源码构建

准备好完整的 LineageOS 18.1 源码、旧版 ARM GCC 4.9 工具链和上述仓库。请使用干净的独立源码树，避免混入其他机型的同名模块或平台修改。以下命令均从源码根目录用 Bash 执行。实测构建环境为旧版工具保留了 Python 2，分区工具则使用 Python 3。

### 1. 应用平台补丁

[patches-18.1](patches-18.1) 中的补丁涉及多个平台仓库。首次构建时执行一次。第一轮只检查全部补丁，检查通过后第二轮才写入。遇到失败请先核对对应项目的分支和已有修改，勿在已打补丁的源码上重复执行。

```bash
(
  set -e
  patch_dir="$PWD/device/xiaomi/pisces/patches-18.1"
  for phase in check apply; do
    while read -r project patch; do
      if [ "$phase" = check ]; then
        git -C "$project" apply --check "$patch_dir/$patch"
      else
        git -C "$project" apply "$patch_dir/$patch"
      fi
    done <<'PATCHES'
system/sepolicy system-sepolicy.patch
frameworks/native frameworks-native.patch
external/swiftshader swiftshader.patch
frameworks/base frameworks-base.patch
frameworks/opt/net/wifi wifi-sleep-reconnect.patch
frameworks/av frameworks-av.patch
frameworks/libs/systemui frameworks-libs-systemui.patch
build/make build-make.patch
packages/apps/Trebuchet trebuchet.patch
packages/apps/Snap snap.patch
system/core system-core-reboot.patch
system/libhidl libhidl.patch
packages/apps/Settings settings.patch
packages/apps/LineageParts lineage-parts.patch
lineage-sdk lineage-sdk-battery-light.patch
hardware/ril hardware-ril.patch
hardware/interfaces hardware-interfaces.patch
hardware/broadcom/libbt broadcom-libbt.patch
hardware/broadcom/nfc broadcom-nfc.patch
hardware/broadcom/wlan broadcom-wlan.patch
PATCHES
  done
)
```

### 2. 编译完整 ROM

```bash
export OUT_DIR=out-pisces LC_ALL=C LANG=C
source build/envsetup.sh
lunch lineage_pisces-user
m bacon
```

产物位于 `out-pisces/target/product/pisces/`，刷机包名为 `lineage-18.1-YYYYMMDD-UNOFFICIAL-pisces.zip`。需要调试时可将产品切换为 `lineage_pisces-userdebug` 或 `lineage_pisces-eng`。配置入口见 [AndroidProducts.mk](AndroidProducts.mk) 和 [BoardConfig.mk](BoardConfig.mk)。

如需单独生成分区工具，在完成环境初始化后运行以下命令。构建工具需要 NDK r21 的 Android API 21 ARM 静态库及源码树内的 Clang。

```bash
(
  set -e
  cd device/xiaomi/pisces
  python3 -B tools/layout/test_plan.py
  python3 -B tools/layout/build.py "$ANDROID_BUILD_TOP" /tmp/pisces-zips
)
```

## 功能与限制

| 项目 | 当前实现和验证重点 |
| --- | --- |
| 显示与浏览器 | 桌面和 Chrome 默认使用 NVIDIA 图形驱动。Via（`mark.via`、`mark.via.gp`）和 Google 登录界面（`com.google.android.gms.ui`）按进程使用 SwiftShader，解决 WebView 内容空白。冷启动可能较慢。 |
| 相机 | Snap 支持前后切换和全景保存。录像使用 NVIDIA AVC 编码，预览和录制共用 1024 × 576 画面，录制中点按可保存同分辨率 JPEG。回归测试需核对横竖屏成片方向。 |
| Wi-Fi | 每台设备使用稳定的独立地址。固件不支持后台扫描时，框架提供熄屏重连扫描。路由器拒绝接入或热点名额耗尽仍会导致断联。 |
| 电源与 USB | 已验证关机充电动画及 MTP 传输。USB 功能切换由设备服务与 init 协作。充电速度受供电端、线缆及设备限流影响。 |
| 传感器 | 加速度、角速度、磁场、气压、环境光和接近均有实机采样。磁场测试应远离磁铁和金属表面。 |
| 待按环境复测 | 蜂窝通话与数据、卫星定位、NFC 读卡、蓝牙双向文件传输和受 DRM 保护内容需结合 SIM 卡、外设或具体服务验证。 |

**内核与安全策略**　当前系统使用 SELinux Enforcing 和策略版本 29。旧版仅支持版本 26 的内核无法加载本系统策略。[兼容补丁](patches-18.1/system-sepolicy.patch) 移除旧内核无法处理的 ioctl 扩展权限规则和对应断言，保留常规权限及 neverallow 检查。此移植的隔离能力受旧内核和专有驱动限制。

## 硬件速查

| 部件 | 规格 |
| --- | --- |
| 平台 | NVIDIA Tegra 4 T114，四核 Cortex-A15 加低功耗伴核，32 位 ARM，GeForce ULP |
| 内存与屏幕 | 2 GB RAM，5 英寸 IPS，1080 × 1920 |
| 相机与音频 | 后置 IMX135 1300 万像素，前置 IMX132 200 万像素，CS42L73 与 ES325 |
| 无线与基带 | Broadcom BCM43341，展讯基带 |
| 传感器与振动 | MPU6050、AK8963、BMP180、ISL29028、DRV2604 |
| 电源 | MAX77665、MAX17042 |

部分检测应用会读到 `ro.soc.manufacturer=NVIDIA` 和 `ro.soc.model=roth (T114)`。`roth` 用于兼容应用的型号识别，选择设备树、驱动和刷机包时始终认准 `pisces`。
