# android_device_xiaomi_pisces

Device tree for the Xiaomi Mi 3 TD (codename **pisces**), LineageOS 18.1.

## Hardware

| Item | Specification |
|---|---|
| SoC | NVIDIA Tegra 4 (T114), 4x Cortex-A15 @ 1.8 GHz + companion core, 32-bit |
| GPU | NVIDIA GeForce ULP |
| RAM / storage | 2 GB / 16 GB eMMC |
| Display | 5.0" IPS, 1080x1920 |
| Cameras | rear Sony IMX135 13 MP, front Sony IMX132 2 MP |
| Audio | Cirrus Logic CS42L73 (main codec) + ES325 voice processor |
| Wireless | Broadcom BCM43341 (Wi-Fi 2.4/5 GHz, BT 4.0, FM) |
| Sensors | MPU-6050 (accel/gyro), AKM8963 (magnetometer), BMP180 (pressure), ISL29028 (light/proximity) |
| Power | MAX77665 PMIC (with flash driver), MAX17042 fuel gauge |
| Vibration | TI DRV2604 |
| Modem | Spreadtrum |
| Partitions | system 4 GiB (repartitioned), cache 384 MiB, userdata ~10 GiB |

## Notes

This repository is the device tree itself: BoardConfig, device makefiles, init,
overlays and HAL configuration.
Companion repositories: `android_vendor_xiaomi_pisces` (blobs),
`android_hardware_nvidia` (HALs), `android_kernel_xiaomi_pisces` (kernel).
Active development branch: `lineage-18.1` (Android 11).

## Engineering build

Use a LineageOS 18.1 checkout with the four lineage-18.1 repositories at
device/xiaomi/pisces, hardware/nvidia, kernel/xiaomi/pisces and vendor/xiaomi/pisces.
Avoid including other devices that unconditionally define the same HALs.
From the source root, apply the compatibility patches once and build.

```sh
git -C system/sepolicy apply "$PWD/device/xiaomi/pisces/patches-18.1/system-sepolicy.patch"
git -C frameworks/native apply "$PWD/device/xiaomi/pisces/patches-18.1/frameworks-native.patch"
git -C external/swiftshader apply "$PWD/device/xiaomi/pisces/patches-18.1/swiftshader.patch"
git -C frameworks/base apply "$PWD/device/xiaomi/pisces/patches-18.1/frameworks-base.patch"
git -C frameworks/opt/net/wifi apply "$PWD/device/xiaomi/pisces/patches-18.1/wifi-sleep-reconnect.patch"
git -C frameworks/av apply "$PWD/device/xiaomi/pisces/patches-18.1/frameworks-av.patch"
git -C frameworks/libs/systemui apply "$PWD/device/xiaomi/pisces/patches-18.1/frameworks-libs-systemui.patch"
git -C build/make apply "$PWD/device/xiaomi/pisces/patches-18.1/build-make.patch"
git -C packages/apps/Trebuchet apply "$PWD/device/xiaomi/pisces/patches-18.1/trebuchet.patch"
git -C packages/apps/Snap apply "$PWD/device/xiaomi/pisces/patches-18.1/snap.patch"
git -C system/core apply "$PWD/device/xiaomi/pisces/patches-18.1/system-core-reboot.patch"
git -C system/libhidl apply "$PWD/device/xiaomi/pisces/patches-18.1/libhidl.patch"
git -C packages/apps/Settings apply "$PWD/device/xiaomi/pisces/patches-18.1/settings.patch"
git -C packages/apps/LineageParts apply "$PWD/device/xiaomi/pisces/patches-18.1/lineage-parts.patch"
git -C lineage-sdk apply "$PWD/device/xiaomi/pisces/patches-18.1/lineage-sdk-battery-light.patch"
git -C hardware/ril apply "$PWD/device/xiaomi/pisces/patches-18.1/hardware-ril.patch"
git -C hardware/interfaces apply "$PWD/device/xiaomi/pisces/patches-18.1/hardware-interfaces.patch"
git -C hardware/broadcom/libbt apply "$PWD/device/xiaomi/pisces/patches-18.1/broadcom-libbt.patch"
git -C hardware/broadcom/nfc apply "$PWD/device/xiaomi/pisces/patches-18.1/broadcom-nfc.patch"
git -C hardware/broadcom/wlan apply "$PWD/device/xiaomi/pisces/patches-18.1/broadcom-wlan.patch"
source build/envsetup.sh
lunch lineage_pisces-eng
m bacon
```

The matching 3.4.113 kernel supports policy versions through 29. Flash boot
and system together. Older kernels capped at version 26 cannot load this
policy. Version 29 preserves the type sets used by userspace when updating
MLS constraints. The compatibility patch still removes the
unsupported ioctl xperm rules (including their matching xperm assertions)
from generated policy on pisces. Normal SELinux permissions and neverallow
checks remain. This limits security compared with Android 11 on a newer kernel.
Treat this as an engineering port. Boot, RIL, cameras and graphics need device
testing. The old Android 9 overlays and patch collections are historical.
Do not copy them over Android 11 platform sources.

## Camera and orientation

Use the matching `hardware/nvidia/pisces/sensors` sources. The MPU6050
shares an IIO buffer between acceleration and angular velocity. The AK8963
uses single measurements through its character device. BMP180 pressure,
ambient light and proximity use the board's input devices 2 through 4.
The HAL checks their names before enabling them. Check all six streams
after a cold boot and after waking the display. Move the phone through
several orientations away from metal for calibration. The HAL keeps bias
estimates in memory and discards them on restart.

The build/make patch bundles Snap JNI libraries for installed APK updates.
To check panorama, switch from photo to panorama and back several times
and check that the preview keeps updating in both modes. For video, the
HAL1 preview stream feeds an external GLES texture. Snap renders each frame
to the NVIDIA AVC encoder at 1024x576 and to the preview SurfaceView.
A tap during recording saves a JPEG at video resolution. Check both
`TegraRecorder` and `TegraViewfinder` in logcat. Check the saved MP4 display
matrix in portrait and landscape on each camera. A flat device can fall
back to display rotation if no orientation event has arrived.

## Storage

The ROM requires a 4096 MiB APP partition. Build portable recovery ZIPs with
`python3 tools/layout/build.py "$ANDROID_BUILD_TOP" /tmp/pisces-zips` in this
device tree. See [the storage guide](tools/layout/README.md) for supported
layouts, validation, and backup requirements. These installers use the device's
own GPT. They require no serial number or donor image.

Run the check-only ZIP first. A READY result means no partitioning is needed.
Expansion and factory restoration erase the systems, cache, user data and
internal storage. Factory restoration recreates separate UDA and STO partitions.
It does not restore files, MIUI or a previously merged layout. The older
`tools/make_layout_zips.py` generated private installers with different rollback
semantics. Do not distribute those packages.
