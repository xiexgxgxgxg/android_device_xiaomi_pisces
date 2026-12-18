# Lineage 18.1 only prefixes the default "out" path. Kernel builds with
# make -C need an absolute O= even with a custom relative OUT_DIR.
ifeq ($(filter /%,$(OUT_DIR)),)
KERNEL_BUILD_OUT_PREFIX := $(abspath .)/
endif
