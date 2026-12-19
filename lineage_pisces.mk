# LineageOS 18.1 (Android 11) product for Xiaomi Mi 3 TD (pisces, Tegra 4)
$(call inherit-product, vendor/lineage/config/common_full_phone.mk)
$(call inherit-product, device/xiaomi/pisces/device_pisces.mk)

PRODUCT_NAME := lineage_pisces
PRODUCT_DEVICE := pisces
PRODUCT_BRAND := Xiaomi
PRODUCT_MODEL := MI 3
PRODUCT_MANUFACTURER := Xiaomi

TARGET_SCREEN_WIDTH := 1080
TARGET_SCREEN_HEIGHT := 1920
PRODUCT_SHIPPING_API_LEVEL := 19
PRODUCT_USE_DYNAMIC_PARTITIONS := false
PRODUCT_COMPRESSED_APEX := false

# ART cannot create a JIT code cache on this kernel. Compile the interactive
# system apps ahead of time even on engineering builds.
WITH_DEXPREOPT_BOOT_IMG_AND_SYSTEM_SERVER_ONLY := false
PRODUCT_DEXPREOPT_SPEED_APPS += SystemUI TrebuchetQuickStep Settings LineageSetupWizard Snap Gallery2
