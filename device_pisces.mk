LOCAL_PATH := device/xiaomi/pisces

$(call inherit-product, $(SRC_TARGET_DIR)/product/full_base.mk)
$(call inherit-product, $(SRC_TARGET_DIR)/product/languages_full.mk)
$(call inherit-product, $(SRC_TARGET_DIR)/product/full_base_telephony.mk)
$(call inherit-product, frameworks/native/build/phone-xhdpi-2048-dalvik-heap.mk)

$(call inherit-product-if-exists, vendor/xiaomi/pisces/pisces-vendor.mk)

DEVICE_PACKAGE_OVERLAYS += $(LOCAL_PATH)/overlay
PRODUCT_CHARACTERISTICS := nosdcard

PRODUCT_DEFAULT_PROPERTY_OVERRIDES += \
    persist.sys.usb.config=adb

PRODUCT_PROPERTY_OVERRIDES += \
    drm.service.enabled=true

PRODUCT_COPY_FILES += \
    frameworks/native/data/etc/android.hardware.bluetooth_le.xml:system/etc/permissions/android.hardware.bluetooth_le.xml \
    frameworks/native/data/etc/android.hardware.camera.flash-autofocus.xml:system/etc/permissions/android.hardware.camera.flash-autofocus.xml \
    frameworks/native/data/etc/android.hardware.camera.front.xml:system/etc/permissions/android.hardware.camera.front.xml \
    frameworks/native/data/etc/android.hardware.camera.xml:system/etc/permissions/android.hardware.camera.xml \
    frameworks/native/data/etc/android.hardware.ethernet.xml:system/etc/permissions/android.hardware.ethernet.xml \
    frameworks/native/data/etc/android.hardware.location.gps.xml:system/etc/permissions/android.hardware.location.gps.xml \
    frameworks/native/data/etc/android.hardware.sensor.accelerometer.xml:system/etc/permissions/android.hardware.sensor.accelerometer.xml \
    frameworks/native/data/etc/android.hardware.sensor.barometer.xml:system/etc/permissions/android.hardware.sensor.barometer.xml \
    frameworks/native/data/etc/android.hardware.sensor.compass.xml:system/etc/permissions/android.hardware.sensor.compass.xml \
    frameworks/native/data/etc/android.hardware.sensor.gyroscope.xml:system/etc/permissions/android.hardware.sensor.gyroscope.xml \
    frameworks/native/data/etc/android.hardware.sensor.light.xml:system/etc/permissions/android.hardware.sensor.light.xml \
    frameworks/native/data/etc/android.hardware.sensor.proximity.xml:system/etc/permissions/android.hardware.sensor.proximity.xml \
    frameworks/native/data/etc/android.hardware.telephony.gsm.xml:system/etc/permissions/android.hardware.telephony.gsm.xml \
    frameworks/native/data/etc/android.hardware.touchscreen.multitouch.jazzhand.xml:system/etc/permissions/android.hardware.touchscreen.multitouch.jazzhand.xml \
    frameworks/native/data/etc/android.hardware.usb.accessory.xml:system/etc/permissions/android.hardware.usb.accessory.xml \
    frameworks/native/data/etc/android.hardware.usb.host.xml:system/etc/permissions/android.hardware.usb.host.xml \
    frameworks/native/data/etc/android.hardware.wifi.direct.xml:system/etc/permissions/android.hardware.wifi.direct.xml \
    frameworks/native/data/etc/android.hardware.wifi.xml:system/etc/permissions/android.hardware.wifi.xml \
    frameworks/native/data/etc/android.software.sip.voip.xml:system/etc/permissions/android.software.sip.voip.xml \
    frameworks/native/data/etc/android.software.sip.xml:system/etc/permissions/android.software.sip.xml \
    frameworks/native/data/etc/handheld_core_hardware.xml:system/etc/permissions/handheld_core_hardware.xml

PRODUCT_COPY_FILES += \
    $(LOCAL_PATH)/permissions/com.broadcom.bt.xml:system/etc/permissions/com.broadcom.bt.xml \
    $(LOCAL_PATH)/permissions/com.broadcom.nfc.xml:system/etc/permissions/com.broadcom.nfc.xml \
    $(LOCAL_PATH)/nfc/libnfc-nci.conf:system/etc/libnfc-nci.conf \
    $(LOCAL_PATH)/permissions/com.nvidia.graphics.xml:system/etc/permissions/com.nvidia.graphics.xml \
    $(LOCAL_PATH)/permissions/com.nvidia.miracast.xml:system/etc/permissions/com.nvidia.miracast.xml \
    $(LOCAL_PATH)/permissions/com.nvidia.nvsi.xml:system/etc/permissions/com.nvidia.nvsi.xml \
    $(LOCAL_PATH)/permissions/com.nvidia.nvstereoutils.xml:system/etc/permissions/com.nvidia.nvstereoutils.xml \
    $(LOCAL_PATH)/permissions/com.nvidia.wifi.xml:system/etc/permissions/com.nvidia.wifi.xml \
    $(LOCAL_PATH)/permissions/com.vzw.nfc.xml:system/etc/permissions/com.vzw.nfc.xml \
    $(LOCAL_PATH)/permissions/org.simalliance.openmobileapi.xml:system/etc/permissions/org.simalliance.openmobileapi.xml

TARGET_BOOTANIMATION_HALF_RES := true

PRODUCT_COPY_FILES += \
    $(LOCAL_PATH)/ramdisk/fstab.first_stage:$(TARGET_COPY_OUT_RAMDISK)/fstab.pisces \
    $(LOCAL_PATH)/ramdisk/fstab.pisces:root/fstab.pisces \
    $(LOCAL_PATH)/ramdisk/fstab.zram_128:root/fstab.zram_128 \
    $(LOCAL_PATH)/ramdisk/fstab.zram_256:root/fstab.zram_256 \
    $(LOCAL_PATH)/ramdisk/fstab.zram_512:root/fstab.zram_512 \
    $(LOCAL_PATH)/ramdisk/init.hdcp.rc:root/init.hdcp.rc \
    $(LOCAL_PATH)/ramdisk/init.modem_imc.rc:root/init.modem_imc.rc \
    $(LOCAL_PATH)/ramdisk/init.modem_sprd.rc:root/init.modem_sprd.rc \
    $(LOCAL_PATH)/ramdisk/init.nv_dev_board.usb.rc:root/init.nv_dev_board.usb.rc \
    $(LOCAL_PATH)/ramdisk/init.pisces.rc:root/init.pisces.rc \
    $(LOCAL_PATH)/ramdisk/init.quickboot.rc:root/init.quickboot.rc \
    $(LOCAL_PATH)/bin/pisces_bt_perm.sh:system/bin/pisces_bt_perm.sh \
    $(LOCAL_PATH)/bin/pisces_net.sh:system/bin/pisces_net.sh \
    $(LOCAL_PATH)/ramdisk/ueventd.pisces.rc:root/ueventd.pisces.rc

PRODUCT_COPY_FILES += \
    $(LOCAL_PATH)/bin/fild:system/vendor/bin/fild \
    $(LOCAL_PATH)/bin/fdl:system/bin/fdl \
    $(LOCAL_PATH)/bin/vpcmd:system/vendor/bin/vpcmd \
    $(LOCAL_PATH)/default-permissions/pisces-bluetooth.xml:system/etc/default-permissions/pisces-bluetooth.xml

PRODUCT_PACKAGES += \
    dumpe2fs \
    pisces_cpu \
    android.hardware.drm@1.3-service.clearkey

# GLES fallback for the Google account UI on Tegra 4 (see frameworks-native.patch).
PRODUCT_PACKAGES += \
    libEGL_swiftshader \
    libGLESv1_CM_swiftshader \
    libGLESv2_swiftshader

PRODUCT_PROPERTY_OVERRIDES += \
    ro.pisces.camera_quirks=1 \
    persist.pisces.gralloc_pidfix=1 \
    persist.pisces.mapper_dedup_free=1 \
    persist.pisces.mapper_snapshot=1 \
    persist.pisces.mapper_handle_cache=1 \
    persist.tegra.idle.minimum_fps=0

PRODUCT_PROPERTY_OVERRIDES += \
    persist.radio.apm_sim_not_pwdn=1

PRODUCT_COPY_FILES += \
    $(LOCAL_PATH)/gps/gps.conf:system/etc/gps.conf \
    $(LOCAL_PATH)/gps/gpsconfigftm.xml:system/etc/gpsconfigftm.xml \
    $(LOCAL_PATH)/gps/gpsconfig.xml:system/etc/gps/gpsconfig.xml

PRODUCT_COPY_FILES += \
    $(LOCAL_PATH)/bluetooth/bt_vendor.conf:system/etc/bluetooth/bt_vendor.conf

PRODUCT_COPY_FILES += \
    hardware/nvidia/pisces/camera/model_frontal.xml:system/etc/model_frontal.xml \
    hardware/nvidia/pisces/camera/nvcamera.conf:system/etc/nvcamera.conf

PRODUCT_COPY_FILES += \
    frameworks/av/media/libstagefright/data/media_codecs_google_audio.xml:system/etc/media_codecs_google_audio.xml \
    frameworks/av/media/libstagefright/data/media_codecs_google_telephony.xml:system/etc/media_codecs_google_telephony.xml \
    frameworks/av/media/libstagefright/data/media_codecs_google_video.xml:system/etc/media_codecs_google_video.xml \
    $(LOCAL_PATH)/media/media_codecs.xml:system/etc/media_codecs.xml \
    $(LOCAL_PATH)/media/media_profiles.xml:system/etc/media_profiles_V1_0.xml \
    $(LOCAL_PATH)/media/enctune.conf:system/etc/enctune.conf

PRODUCT_COPY_FILES += \
    $(LOCAL_PATH)/audio/asound.conf:system/etc/asound.conf \
    $(LOCAL_PATH)/audio/audio_effects.conf:system/vendor/etc/audio_effects.conf \
    $(LOCAL_PATH)/audio/audio_policy.conf:system/etc/audio_policy.conf \
    $(LOCAL_PATH)/audio/nvaudio_conf.xml:system/etc/nvaudio_conf.xml

PRODUCT_PACKAGES += \
    audio.primary.pisces \
    audio.usb.default \
    audio.r_submix.default \
    libaudioutils \
    tinycap \
    tinymix \
    tinypcminfo \
    tinyplay

PRODUCT_COPY_FILES += \
    $(call find-copy-subdir-files,*,$(LOCAL_PATH)/keylayout,system/usr/keylayout)

PRODUCT_PACKAGES += \
    lights.pisces

PRODUCT_PACKAGES += \
    e2fsck

PRODUCT_PACKAGES += \
    android.hardware.usb@1.0-service \
    android.hardware.usb.gadget@1.0-service.pisces \
    android.hardware.light@2.0-impl \
    android.hardware.light@2.0-service \
    android.hardware.sensors@1.0-service \
    android.hardware.sensors@1.0-impl \
    sensors.pisces \
    android.hardware.vibrator@1.0-impl \
    android.hardware.vibrator@1.0-service \
    vibrator.pisces

PRODUCT_PACKAGES += \
    hostapd \
    wpa_supplicant \
    wpa_supplicant.conf

PRODUCT_PACKAGES += \
    libshim_list

PRODUCT_PACKAGES += \
    android.hardware.graphics.composer@2.1-service \
    libshim_atomic \
    libnvcpl_pisces

PRODUCT_PACKAGES += \
    android.hardware.keymaster@4.0-service \
    android.hardware.gatekeeper@1.0-service.software \
    android.hardware.health@2.1-impl \
    android.hardware.health@2.1-service \
    android.hardware.power@1.0-impl \
    android.hardware.power@1.0-service

PRODUCT_PACKAGES += \
    android.hardware.graphics.mapper@2.0-impl

PRODUCT_PACKAGES += \
    android.hardware.graphics.allocator@2.0-service \
    android.hardware.graphics.allocator@2.0-impl

PRODUCT_COPY_FILES += \
    vendor/xiaomi/pisces/proprietary/lib/hw/gralloc.tegra.so:system/vendor/lib/hw/gralloc.tegra.so

PRODUCT_COPY_FILES += \
    $(LOCAL_PATH)/audio/audio_policy_configuration.xml:system/vendor/etc/audio_policy_configuration.xml \
    $(LOCAL_PATH)/audio/audio_policy_volumes.xml:system/vendor/etc/audio_policy_volumes.xml \
    $(LOCAL_PATH)/audio/default_volume_tables.xml:system/vendor/etc/default_volume_tables.xml

PRODUCT_PACKAGES += \
    android.hardware.audio@6.0-impl \
    android.hardware.audio.effect@6.0-impl \
    android.hardware.audio.service

PRODUCT_PACKAGES += \
    android.hardware.wifi@1.0-service \
    libwifi-hal \
    wpa_supplicant

PRODUCT_PACKAGES += \
    Bluetooth \
    android.hardware.bluetooth@1.0-impl \
    android.hardware.bluetooth@1.0-service \
    libbt-vendor

PRODUCT_PACKAGES += \
    android.hardware.camera.provider@2.4-impl \
    camera.pisces \
    android.hardware.camera.provider@2.4-service \
    libyuv \
    libpisces_camshim \
    libpisces_beauty_disabled \
    libpisces_rilshim

PRODUCT_PACKAGES += \
    Snap

PRODUCT_COPY_FILES += \
    vendor/xiaomi/pisces/proprietary/lib/hw/camera.pisces-compat.so:system/vendor/lib/hw/camera.vendor.tegra.so

PRODUCT_COPY_FILES += \
    $(LOCAL_PATH)/privapp-permissions-bluetooth.xml:system/etc/permissions/privapp-permissions-pisces-bluetooth.xml

PRODUCT_PACKAGES += NfcNci Tag android.hardware.nfc@1.0-service android.hardware.nfc@1.0-impl nfc_nci.bcm2079x.default
PRODUCT_COPY_FILES += frameworks/native/data/etc/android.hardware.nfc.xml:system/etc/permissions/android.hardware.nfc.xml

# NVIDIA OMX bridge from the stock image. Keep the platform OMX service and
# its normal SELinux domain. This device uses the non-Treble linker layout.
PRODUCT_COPY_FILES += \
    $(LOCAL_PATH)/omx-system/lib/libstagefrighthw.so:system/lib/libstagefrighthw.so

PRODUCT_PACKAGES += PiscesWifiOverlay

# Broadcom standalone GNSS with the Android 1.0 passthrough adapter.
PRODUCT_PACKAGES += \
    android.hardware.gnss@1.0-service \
    android.hardware.gnss@1.0-impl \
    libpisces_gpsshim
