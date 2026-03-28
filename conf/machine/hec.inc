#@TYPE: Machine
#@NAME: Hach machine configuration based on Variscite VAR-DART-6UL
#@SOC: i.MX6ULL
#@DESCRIPTION: Machine configuration for Hach products
#@MAINTAINER: Hach Company <contact@hach.com>
#
# http://www.hach.com

# Pull in almost everything from the original Variscite machine configuration file
require conf/machine/imx6ul-var-dart.conf

MACHINEOVERRIDES =. "imx6ul-var-dart:hach-common:"

# Immediately undo what variscite_bcm43xx.inc & variscite.inc added. No wireless support for Hach products on i.MX6ULL
MACHINE_EXTRA_RDEPENDS:remove = " \
    bcm43xx-utils \
    brcm-patchram-plus \
    linux-firmware-bcm4339 \
    linux-firmware-bcm43430 \
"

MACHINE_FEATURES:remove = " \
    pci \
    bluetooth \
    wifi \
    nxpiw612-sdio \
"

# Remove the imx6q SDMA firmware from the image since it is embedded into the kernel for i.MX6ULL based Hach products.
# This is added at Variscite BSP machine file 'conf/machine/imx6ul-var-dart.conf'
MACHINE_FIRMWARE:remove = " linux-firmware-imx-sdma-imx6q"

# Set preferred connectivity manager to NetworkManager and remove systemd-networkd which is added by Variscite's include
# file 'variscite.inc' based on DISTRO 'b2qt' which is not used for Hach products.
PREFERRED_CONNECTIVITY_MANAGER = "networkmanager"
PREFERRED_CONNECTIVITY_MANAGER_PACKAGES	= " \
    ${@bb.utils.contains('PREFERRED_CONNECTIVITY_MANAGER', 'networkmanager', '${NETMAN_PACKAGES}','', d)} \
"

# Remove raw NAND support, it is added by 'include/variscite_ubi.inc' and this file added as required by 'imx6ul-var-dart.conf'
# Variscite's include file 'variscite_ubi.inc' adds raw NAND support, which is not needed for Hach products leveraging
# eMMC flash part on SoM. Unfortunately, Variscite doesn't handle NAND vs eMMC Machine features based on SKUs.
MACHINE_FEATURES:remove = " nand-flash"
IMAGE_FSTYPES:remove = " ubi multiubi"

#MACHINE_FEATURES:append = " "

# Override WKS file to configure image partitioning for i.MX6ULL Hach products
SOC_DEFAULT_WKS_FILE = "hach-imx-uboot-spl-bootpart.wks.in"

# This is added at Variscite BSP layer 'variscite.inc'
#   - 'packagegroup-tools-bluetooth' brings in bluetooth related packages that are not needed and located in,
#       - meta-openembedded/meta-oe/recipes-connectivity/packagegroups/packagegroup-tools-bluetooth.bb
CORE_IMAGE_EXTRA_INSTALL:remove = " \
    packagegroup-tools-bluetooth \
"

# Disable virtualization features for i.MX6ULL based Hach products, This is added at Variscite BSP layer 'variscite.inc'
DISTRO_FEATURES:remove = " virtualization cellular"

#
# Generic Linux Kernel DTS Name for all MACHINEs, Do Note that each MACHINE needs to have their hardware specific DTS
# file in to respective MACHINE directory under kernel recipe override so that during runtime appropriate DTS will be
# compiled and installed. ONLY Name is generic but not the content.
#
# KERNEL_DEVICETREE = " \
#     nxp/imx/hach_device.dtb \
# "

# Enable TPM support via Variscite's include file
require conf/machine/include/variscite-tpm.inc

# Set default SDK path
SDKPATH = "/opt/hachdev/sdk/hec/${PROJECT}/target"

# Append project name to the image file name. This helps to easily identify images built for different projects.
IMAGE_MACHINE_SUFFIX = "-${PROJECT}"

USE_VT = "0"
