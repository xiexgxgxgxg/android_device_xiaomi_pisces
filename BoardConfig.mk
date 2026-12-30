# inherit from the proprietary version
-include vendor/xiaomi/pisces/BoardConfigVendor.mk

LOCAL_PATH := device/xiaomi/pisces

TARGET_NO_BOOTLOADER := true
TARGET_NO_RADIOIMAGE := true
TARGET_TEGRA_VERSION := t114
TARGET_TEGRA_FAMILY := t11x

TARGET_BOARD_PLATFORM := tegra
TARGET_BOOTLOADER_BOARD_NAME := pisces

# Architecture
TARGET_ARCH := arm
TARGET_ARCH_VARIANT := armv7-a-neon
TARGET_CPU_ABI := armeabi-v7a
TARGET_CPU_ABI2 := armeabi
TARGET_CPU_SMP := true
TARGET_CPU_VARIANT := cortex-a15
TARGET_ARCH_VARIANT_CPU := cortex-a15

TARGET_USE_TEGRA_BIONIC_OPTIMIZATION := true
TARGET_USE_TEGRA11_MEMCPY_OPTIMIZATION := true
ARCH_ARM_HAVE_TLS_REGISTER := true

# Skip droiddoc build to save build time
BOARD_SKIP_ANDROID_DOC_BUILD := true
WITHOUT_CHECK_API := true

# use prebuilt webview chrome to save build time
PRODUCT_PREBUILT_WEBVIEWCHROMIUM := yes

BOARD_KERNEL_CMDLINE     += androidboot.hardware=$(TARGET_BOOTLOADER_BOARD_NAME)
BOARD_KERNEL_BASE        := 0x10000000
BOARD_KERNEL_PAGESIZE    := 2048
BOARD_MKBOOTIMG_ARGS     := --ramdisk_offset 0x02000000 --tags_offset 0x00000100

# fix this up by examining /proc/mtd on a running device
TARGET_USERIMAGES_USE_EXT4         := true
BOARD_BOOTIMAGE_PARTITION_SIZE     := 0x01000000
BOARD_RECOVERYIMAGE_PARTITION_SIZE := 0x01000000
BOARD_SYSTEMIMAGE_PARTITION_SIZE := 4294967296
BOARD_USERDATAIMAGE_PARTITION_SIZE := 10716446720
BOARD_CACHEIMAGE_PARTITION_SIZE    := 402653184
BOARD_CACHEIMAGE_FILE_SYSTEM_TYPE := ext4
BOARD_FLASH_BLOCK_SIZE             := 131072

# Flags

# logd

# netd: on the 3.4 kernel the gateway of a route is resolved through the main
# table (the kernel only creates connected routes there), so netd has to install
# the RULE_PRIORITY_DIRECTLY_CONNECTED "lookup main" rule.  Without it every
# default route via the DHCP gateway fails with ENETUNREACH ("Error adding
# route 0.0.0.0/0 -> <gw> wlan0 to table 1007: Network is unreachable"), the
# device keeps only its subnet route and cannot reach DNS or the internet.
TARGET_NEEDS_NETD_DIRECT_CONNECT_RULE := true

# kernel: built from source (merged 3.4.113 tree)
TARGET_KERNEL_SOURCE := kernel/xiaomi/pisces
TARGET_KERNEL_CONFIG := tegra11_pisces_user_defconfig
TARGET_KERNEL_ARCH := arm
TARGET_KERNEL_CROSS_COMPILE_PREFIX := arm-linux-androideabi-
KERNEL_TOOLCHAIN := $(abspath prebuilts/gcc/linux-x86/arm/arm-linux-androideabi-4.9/bin)
BOARD_KERNEL_IMAGE_NAME := zImage

# Power
# TARGET_POWERHAL_VARIANT removed: no tegra power HAL in Android 9 tree

# Audio
# pisces: A9 uses the XML audio policy configuration
USE_XML_AUDIO_POLICY_CONF := 1
TARGET_NEED_CUTILS_LIST_SYMBOLS := 1
# TARGET_LDPRELOAD removed for bring-up (CM12-era shims)

# Bluetooth
BOARD_HAVE_BLUETOOTH := true
BOARD_HAVE_BLUETOOTH_BCM := true
BOARD_BLUETOOTH_BDROID_BUILDCFG_INCLUDE_DIR := $(LOCAL_PATH)/bluetooth

# init
INIT_MI3TD_HACK := true
# TARGET_INIT_VENDOR_LIB removed for bring-up (A9 init headers are C++)

# boot
TARGET_BOOTANIMATION_TEXTURE_CACHE := true

# Recovery
TARGET_RECOVERY_FSTAB            := $(LOCAL_PATH)/recovery/recovery.fstab
RECOVERY_FSTAB_VERSION           := 2
TARGET_RECOVERY_PIXEL_FORMAT     := "RGBX_8888"
BOARD_HAS_NO_SELECT_BUTTON       := true

# ril
#BOARD_PROVIDES_LIBRIL:= true

# GPS
BOARD_HAVE_GPS_BCM := true

# Charger, healthd, alarm
BOARD_CHARGER_DISABLE_INIT_BLANK := true
BOARD_CHARGER_ENABLE_SUSPEND := true
BOARD_CHARGER_SHOW_PERCENTAGE := true
# libhealthd.pisces removed for Lineage 16 bring-up (old android_alarm.h)
BOARD_RTC_WAKEALARM_PATH := /sys/class/rtc/rtc0/wakealarm
# BOARD_HEALTHD_CUSTOM_CHARGER_RES removed for bring-up
BACKLIGHT_PATH           := /sys/class/backlight/lm3533-backlight0/brightness
SECONDARY_BACKLIGHT_PATH := /sys/class/backlight/lm3533-backlight1/brightness

# Graphics
USE_OPENGL_RENDERER := true
VSYNC_EVENT_PHASE_OFFSET_NS := 7500000
SF_VSYNC_EVENT_PHASE_OFFSET_NS := 5000000
NUM_FRAMEBUFFER_SURFACE_BUFFERS := 3

# Wlan
BOARD_WLAN_DEVICE                := bcmdhd
WPA_SUPPLICANT_VERSION           := VER_0_8_X
BOARD_WPA_SUPPLICANT_DRIVER      := NL80211
BOARD_WPA_SUPPLICANT_PRIVATE_LIB := lib_driver_cmd_$(BOARD_WLAN_DEVICE)
BOARD_HOSTAPD_DRIVER             := NL80211
BOARD_HOSTAPD_PRIVATE_LIB        := lib_driver_cmd_$(BOARD_WLAN_DEVICE)
WIFI_DRIVER_FW_PATH_PARAM        := "/sys/module/bcmdhd/parameters/firmware_path"
WIFI_DRIVER_FW_PATH_AP           := "/vendor/firmware/bcm43341/fw_bcmdhd_apsta.bin"
WIFI_DRIVER_FW_PATH_STA          := "/vendor/firmware/bcm43341/fw_bcmdhd.bin"
WIFI_DRIVER_FW_PATH_P2P          := "/vendor/firmware/bcm43341/fw_bcmdhd_p2p.bin"
WIFI_DRIVER_MODULE_DEVICE        := bcmdhd

# VPN
NETD_DISABLE_MULTIUSER_VPN := true

# Sensors

# Use Android 11 platform policy and generate contexts at build time.
BOARD_KERNEL_CMDLINE += androidboot.selinux=enforcing androidboot.init_fatal_reboot_target=recovery
TARGET_NEEDS_PLATFORM_TEXT_RELOCATIONS := true
BOARD_ROOT_EXTRA_FOLDERS += persist
BOARD_USE_LEGACY_MMAP := true
BUILD_BROKEN_ELF_PREBUILT_PRODUCT_COPY_FILES := true
TARGET_KERNEL_ADDITIONAL_FLAGS := LOCALVERSION= HOSTCFLAGS="-fcommon -fuse-ld=lld"
DEVICE_MANIFEST_FILE := $(LOCAL_PATH)/manifest.xml
# Retain constraint type sets for userspace policy updates on the 3.4 backport.
POLICYVERS := 29
BOARD_VENDOR_SEPOLICY_DIRS += device/xiaomi/pisces/sepolicy-r
BOARD_PLAT_PRIVATE_SEPOLICY_DIR += device/xiaomi/pisces/sepolicy-system-ext

# The last MIUI V9.2.3.0.KXCCNEK image reports this Android patch date.
# It is the baseline for the legacy blobs, with no separate stock vendor SPL.
VENDOR_SECURITY_PATCH := 2016-12-01
BOARD_CUSTOM_BT_CONFIG := device/xiaomi/pisces/bluetooth/vnd_pisces.txt
