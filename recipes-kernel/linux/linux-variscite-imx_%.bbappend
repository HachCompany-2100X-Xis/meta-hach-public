# Copyright (C) 2013-2016 Freescale Semiconductor
# Copyright 2017 NXP
# Copyright 2018-2024 Variscite Ltd.
# Copyright 2026 Hach Company
# Released under the MIT license (see COPYING.MIT for the terms)

FILESEXTRAPATHS:prepend := "${THISDIR}/${PN}:"

# Embed sdma-imx6q.bin into the kernel image for early synchronous load.
DEPENDS += "firmware-imx"

# Keep these defs here as reference - they are set by linux-variscite-imx_6.18.bb.
#SRCBRANCH = "lf-6.18.y_6.18.20-2.0.0_var01"
#SRC_URI = "${KERNEL_SRC};branch=${SRCBRANCH}"
#SRCREV = "0cc0030d66de5b206dc2665e1dda129bb338570c"

BASE_DTSI ?= "hach_rev3.dtsi"
HACH_DTS_FILENAME = "hach_device.dts"
DTS_KERNEL_SRC_LOCATION ?= "arch/arm/boot/dts/nxp/imx"

SRC_URI:append = " \
    file://defconfig \
    file://power-management.cfg \
    file://sdma-embedded.cfg \
    file://cve-debug-info.cfg \
    \
    file://${BASE_DTSI} \
    file://${HACH_DTS_FILENAME} \
    \
    file://0001-dmaengine-imx-sdma-enable-clocks-in-suspend-resume.patch \
    file://0007-i2c-imx-mark-the-adapter-suspended-before-gating-the-clock.patch \
    file://0009-usb-chipidea-do-not-flush-the-frozen-otg-workqueue-in-suspend.patch \
    file://0010-power-supply-bq25890-make-the-recharge-threshold-configurable.patch \
    file://0011-power-supply-bq25890-stop-ntc-chatter-from-flooding-uevents.patch \
    file://0012-power-supply-bq25890-release-dsel-after-a-cdp-detection.patch \
    file://0013-power-supply-bq25890-disable-the-batfet-full-system-reset.patch \
"

KBUILD_DEFCONFIG:imx6ul-var-dart = ""
KBUILD_DEFCONFIG:${MACHINE} = ""

# This is the kernel version we use. Keep it commented out, it is here only for information of the kernel version.
#LINUX_VERSION = "6.18.20"
LINUX_VERSION_EXTENSION = "-hach-${MACHINE}"

# 1. Ensure the dependency is staged before kernel configuration, so the .bin file is available for copying into the
#    kernel source tree.
#
# NOTE: Both 'linux-firmware' and 'firmware-imx' can provide sdma-imx6q.bin. firmware-imx's do_install DELETES it when
#       IMX_USE_LINUX_FIRMWARE_SDMA is non-zero, and the recipe itself defaults that to "1". We get the file anyway
#       because meta-imx/meta-imx-bsp/conf/layer.conf pins IMX_USE_LINUX_FIRMWARE_SDMA = "0" with a hard assignment at
#       layer-config scope, which beats the recipe default. Verified still present in wrynose (meta-imx-bsp layer.conf:55).
#       If that ever changes, do_configure:prepend below fails loudly and the fix is to set it back to "0" in hec.inc.
do_configure[depends] += "firmware-imx:do_populate_sysroot"

# 2. Dynamically copy from the sysroot to the kernel source during the configure step, ensuring the firmware is available
#    for embedding into the kernel.
do_configure:prepend() {
    # Define the source path in the sysroot
    IMX_SDMA_REL_PATH="/firmware/imx/sdma/"
    IMX_SDMA_FIRMWARE="sdma-imx6q.bin"
    SYSROOT_FW_PATH="${STAGING_DIR_TARGET}${nonarch_base_libdir}${IMX_SDMA_REL_PATH}${IMX_SDMA_FIRMWARE}"

    if [ -f "$SYSROOT_FW_PATH" ]; then
        if [ ! -d "${S}${IMX_SDMA_REL_PATH}" ]; then
            bbnote "Expected directory ${S}${IMX_SDMA_REL_PATH} does not exist. So creating it at ${S}${IMX_SDMA_REL_PATH}"
            mkdir -p ${S}${IMX_SDMA_REL_PATH}
        fi

        cp "$SYSROOT_FW_PATH" "${S}${IMX_SDMA_REL_PATH}${IMX_SDMA_FIRMWARE}"
    else
        # Troubleshooting: List what IS there if it fails
        bbfatal "Could not find firmware (${IMX_SDMA_FIRMWARE}) at $SYSROOT_FW_PATH to be copied into kernel source for embedding. \n
                 Check if firmware-imx recipe is correctly installing the firmware and that the path is correct. \n
                 Also check if the dependency on firmware-imx:do_populate_sysroot is set correctly for do_configure."
    fi
}

# Install HACH's base DTSI & DTS files to the kernel source tree so they can be used for building the device tree blobs.
do_configure:append() {
    cp ${UNPACKDIR}/${BASE_DTSI}         ${S}/${DTS_KERNEL_SRC_LOCATION}
    cp ${UNPACKDIR}/${HACH_DTS_FILENAME} ${S}/${DTS_KERNEL_SRC_LOCATION}
}

COMPATIBLE_MACHINE = ".*" 

# Read-only root: U-Boot's EROFS driver does not follow symlinks, so ship /boot/zImage as a hard link instead of the
# symlink the package postinst creates (the deploy directory keeps its links).
do_install:append:hach-rofs() {
    for t in ${KERNEL_IMAGETYPES}; do
        ln -f ${D}/${KERNEL_IMAGEDEST}/$t-${KERNEL_VERSION} ${D}/${KERNEL_IMAGEDEST}/$t
    done
}
python () {
    if bb.utils.contains('DISTRO_FEATURES', 'hach-rofs', True, False, d):
        for t in d.getVar('KERNEL_IMAGETYPES').split():
            d.delVar('pkg_postinst:%s-image-%s' % (d.getVar('KERNEL_PACKAGE_NAME'), t.lower()))
}

# NVD's CPE is linux:linux_kernel as name convention (vendor:product)
CVE_PRODUCT = "linux:linux_kernel"

# With DWARF, -src picks up generated mach-types.h, whose header comment names the source path. Debug-only, not shipped.
INSANE_SKIP:${PN}-src += "buildpaths"

# The image's kernel CVE check compares the kernel source and build trees with a fingerprint recorded here. Facts
# restored from sstate describe another build's trees, so the check would skip. Always run this task after a real
# compile instead.
do_populate_cyclonedx[depends] += "${PN}:do_compile"
deltask do_populate_cyclonedx_setscene
