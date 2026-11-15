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

# Remove raw NAND support, it is added by 'include/variscite_ubi.inc' & file added as required by 'imx6ul-var-dart.conf'
# Variscite's include file 'variscite_ubi.inc' adds raw NAND support, which is not needed for Hach products leveraging
# eMMC flash part on SoM. Unfortunately, Variscite doesn't handle NAND vs eMMC Machine features based on SKUs.
MACHINE_FEATURES:remove = " nand-flash"
IMAGE_FSTYPES:remove = " ubi multiubi"

# Hach buys the eMMC-only DART-6UL SKU, so the NAND u-boot is dead weight. Variscite's 'nand sd' is a weak assignment
# (imx6ul-var-dart.conf) precisely so it can be overridden
#
# Two things are coupled to this and must move together:
#   - UBOOT_INITIAL_ENV_DEVICE below: u-boot-variscite.bb unconditionally symlinks /etc/u-boot-initial-env to 
#     u-boot-initial-env-${UBOOT_INITIAL_ENV_DEVICE}, & that file only exists for a config type that was actually built,
#     so leaving it at 'nand' would dangle.
#   - hach-recovery-image.bb's VAR_RECOVERY_IMAGES: var-recovery.bbclass bb.fatal()s on a missing artifact,
#     so SPL-nand and u-boot.img-nand had to be dropped from that list.
UBOOT_CONFIG = "sd"
UBOOT_INITIAL_ENV_DEVICE = "sd"

# Custom apps to append/remove placeholder
#MACHINE_FEATURES:append = " "
#CORE_IMAGE_EXTRA_INSTALL:remove = " "
#DISTRO_FEATURES:remove = " "

# Override WKS file to configure image partitioning for i.MX6ULL Hach products
SOC_DEFAULT_WKS_FILE = "hach-imx-uboot-spl-bootpart.wks.in"

# Generic Linux Kernel DTS Name for all MACHINEs, Do Note that each MACHINE needs to have their hardware specific DTS
# file in to respective MACHINE directory under kernel recipe override so that during runtime appropriate DTS will be
# compiled and installed. ONLY Name is generic but not the content.
#
KERNEL_DEVICETREE = " \
     nxp/imx/hach_device.dtb \
"

# Append project name to the image file name. This helps to easily identify images built for different projects.
IMAGE_MACHINE_SUFFIX = "-${PROJECT}"

USE_VT = "0"

# eMMC layout and mount points of the fixed partitions, as created by the installer (mx6ul_mx7_install_yocto.sh):
# p1 rootfs1, p2 rootfs2 (A/B banks), p3 data, p4 user. Recipes that mount, ignore or update these partitions read
# these variables instead of hard-coding them. Weak defaults, so an NPD machine config can override any of them.
HACH_MMC_DEV       ??= "mmcblk1"
HACH_ROOTFS_A_PART ??= "1"
HACH_ROOTFS_B_PART ??= "2"
HACH_DATA_PART     ??= "3"
HACH_USER_PART     ??= "4"
HACH_DATA_LABEL    ??= "data"
HACH_USER_LABEL    ??= "user"

# Same paths udev-extraconf's automount has always used (<label>-<device>), so the application, umtprd and sys.env
# need no change.
HACH_DATA_DIR ??= "/run/media/${HACH_DATA_LABEL}-${HACH_MMC_DEV}p${HACH_DATA_PART}"
HACH_USER_DIR ??= "/run/media/${HACH_USER_LABEL}-${HACH_MMC_DEV}p${HACH_USER_PART}"
