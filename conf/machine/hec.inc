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
# - UBOOT_INITIAL_ENV_DEVICE (u-boot-variscite bbappend): u-boot-variscite.bb unconditionally symlinks /etc/u-boot-initial-env to 
#   u-boot-initial-env-${UBOOT_INITIAL_ENV_DEVICE}, & that file only exists for a config type that was actually built,
#   so leaving it at 'nand' would dangle.
# - hach-recovery-image.bb's VAR_RECOVERY_IMAGES: var-recovery.bbclass bb.fatal()s on a missing artifact,
#   so SPL-nand and u-boot.img-nand had to be dropped from that list.
UBOOT_CONFIG = "sd"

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

# System disk (holds the A/B root banks and fixed partitions) layout, as the installer creates it. NPD may override.
HACH_SYSTEM_DISK   ??= "mmcblk1"
HACH_ROOTFS_A_PART ??= "1"
HACH_ROOTFS_B_PART ??= "2"
HACH_DATA_PART     ??= "3"
HACH_USER_PART     ??= "4"
HACH_DATA_LABEL    ??= "data"
HACH_USER_LABEL    ??= "user"

# Same paths udev automount always used, so the app, umtprd etc need no change.
HACH_DATA_DIR ??= "/run/media/${HACH_DATA_LABEL}-${HACH_SYSTEM_DISK}p${HACH_DATA_PART}"
HACH_USER_DIR ??= "/run/media/${HACH_USER_LABEL}-${HACH_SYSTEM_DISK}p${HACH_USER_PART}"

# The only persistent writable places on a RO root, so no exec/suid/dev. nofail: a bad partition must not stop boot.
# No device timeout: a slow udev must delay the services that need the partition, not fail them for good.
HACH_DATA_MOUNT_OPTS ??= "noatime,nosuid,nodev,noexec,nofail,x-systemd.device-timeout=infinity"
HACH_USER_MOUNT_OPTS ??= "noatime,nosuid,nodev,noexec,nofail,x-systemd.device-timeout=infinity"

# udev KERNEL match for removable media to automount, e.g. "sd*" (USB) or "sd*|mmcblk0*". Empty: no automount.
HACH_AUTOMOUNT_DEVICES ??= ""

# Options for automounted removable media; users can plug in anything.
HACH_AUTOMOUNT_OPTS ??= "nosuid,nodev,noexec"
