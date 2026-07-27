# Copyright (C) 2013-2016 Freescale Semiconductor
# Copyright 2017 NXP
# Copyright 2018-2024 Variscite Ltd.
# Copyright 2026 Hach Company
# Released under the MIT license (see COPYING.MIT for the terms)

FILESEXTRAPATHS:prepend := "${THISDIR}/${PN}:"

# Embed sdma-imx6q.bin into the kernel image for early synchronous load.
DEPENDS += "firmware-imx"

# Keep these defs here as reference.
#SRCBRANCH = "lf-6.6.y_6.6.52-2.2.0_var01"
#SRC_URI = "${KERNEL_SRC};branch=${SRCBRANCH}"
#SRCREV = "f12bfe6d61b105c95184b7d4015e9969c2a8a622"

BASE_DTSI ?= "hach.dtsi"
HACH_DTS_FILENAME = "hach_device.dts"
DTS_KERNEL_SRC_LOCATION ?= "arch/arm/boot/dts/nxp/imx"

SRC_URI:append = " \
    file://defconfig \
    file://power-management.cfg \
    file://sdma-embedded.cfg \
    \
    file://${BASE_DTSI} \
    file://${HACH_DTS_FILENAME} \
    \
    file://0004-rtc-pcf2131-only-register-watchdog-if-reset-source-enabled.patch \
    file://0006-dmaengine-imx-sdma-enable-clocks-in-suspend-resume.patch \
"

KBUILD_DEFCONFIG:imx6ul-var-dart = ""
KBUILD_DEFCONFIG:${MACHINE} = ""

# This is the kernel version we use. Keep it commented out, it is here only for information of the kernel version.
#LINUX_VERSION = "6.6.52"
LINUX_VERSION_EXTENSION = "-hach-${MACHINE}"

# 1. Ensure the dependency is staged before kernel configuration, so the .bin file is available for copying into the
#    kernel source tree.
#
# NOTE: There are two recipes, 'linuxs-firmware' & 'firmware-imx' that can provide the sdma-imx6q.bin firmware. The 
#       'firmware-imx' is the one we want to use for embedding into the kernel, so we set the dependency on it here. 
#       If 'linux-firmware' is used instead, make sure to set IMX_USE_LINUX_FIRMWARE_SDMA=1 in local.conf OR .bbappend 
#       OR MACHINE INC file 'hec.inc' to ensure the .bin file is removed from 'firmware-imx' and only provided by 
#       'linux-firmware'. This IMX_USE_LINUX_FIRMWARE_SDMA variable is checked in the 'firmware-imx' recipe to determine
#       whether to remove the .bin file from that package or not.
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
    cp ${WORKDIR}/${BASE_DTSI}         ${S}/${DTS_KERNEL_SRC_LOCATION}
    cp ${WORKDIR}/${HACH_DTS_FILENAME} ${S}/${DTS_KERNEL_SRC_LOCATION}
}

COMPATIBLE_MACHINE = ".*" 
