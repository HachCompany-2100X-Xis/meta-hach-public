DESCRIPTION = "Hach bootable recovery SD card image used for installing image on the eMMC or NAND."
LICENSE = "MIT"
SUMMARY = "Hach SD recovery/install image"

# Set the actual rootfs image recipe for var-recovery.bbclass
VAR_RECOVERY_SD_IMAGE = "recipes-hach/images/hach-image.bb"

# Set the name of the rootfs image
VAR_RECOVERY_TARGET_ROOTFS = "hach-image"

# Read-only root: carry the raw image, which the installer writes with dd (mx6ul_mx7_install_yocto.sh).
VAR_RECOVERY_TARGET_ROOTFS_TYPES:hach-rofs = ".${HACH_ROFS_FSTYPE}"

VAR_RECOVERY_DEPENDS_IMX6_7 = "u-boot"
VAR_RECOVERY_DEPENDS_IMX8_9 = "imx-boot"

VAR_RECOVERY_DEPENDS:mx6-nxp-bsp = "${VAR_RECOVERY_DEPENDS_IMX6_7}"
VAR_RECOVERY_DEPENDS:mx7-nxp-bsp = "${VAR_RECOVERY_DEPENDS_IMX6_7}"
VAR_RECOVERY_DEPENDS:mx8-nxp-bsp = "${VAR_RECOVERY_DEPENDS_IMX8_9}"
VAR_RECOVERY_DEPENDS:mx9-nxp-bsp = "${VAR_RECOVERY_DEPENDS_IMX8_9}"

# NAND artifacts are absent because hec.inc sets UBOOT_CONFIG = "sd" (eMMC-only SoM), and var-recovery.bbclass
# bb.fatal()s on any listed file it cannot find.
VAR_RECOVERY_IMAGES_IMX6_7 = " \
    ${IMAGE_BOOT_FILES} \
    SPL-sd \
    u-boot.img-sd \
"

VAR_RECOVERY_IMAGES_IMX8_9 = "imx-boot"

VAR_RECOVERY_IMAGES:mx6-nxp-bsp = "${VAR_RECOVERY_IMAGES_IMX6_7}"
VAR_RECOVERY_IMAGES:mx7-nxp-bsp = "${VAR_RECOVERY_IMAGES_IMX6_7}"

VAR_RECOVERY_IMAGES:mx8-nxp-bsp = "${VAR_RECOVERY_DEPENDS_IMX8_9}"
VAR_RECOVERY_IMAGES:mx9-nxp-bsp = "${VAR_RECOVERY_DEPENDS_IMX8_9}"

# The file must then be renamed to follow the install_yocto.sh standard name.
VAR_RECOVERY_IMAGE_RENAME[imx-boot] = "imx-boot-sd.bin"

# Use the var-recovery bbclass
inherit var-recovery

# var-recovery can install to NAND, but it is too big to be installed on NAND
IMAGE_FSTYPES:remove = " ubi multiubi"

# Ensure we have the non-busybox version of tar, since install_yocto.sh depends on it.
IMAGE_INSTALL:append = " tar"

# Product name for the delivered recovery images.
IMAGE_NAME = "${HACH_PRODUCT_IMAGE_NAME}-Recovery_${HACH_PRODUCT_IMAGE_VERSION}"
IMAGE_LINK_NAME = "${HACH_PRODUCT_IMAGE_NAME}-Recovery"

# Skipping the export also avoids colliding with hach-image over the shared cyclonedx-export deploy directory.
ROOTFS_POSTUNINSTALL_COMMAND:remove = "do_export_cyclonedx;"
do_deploy_cyclonedx[dirs] = "${CYCLONEDX_TMP_EXPORT_DIR}"

COMPATIBLE_MACHINE = "(mx6-nxp-bsp|mx7-nxp-bsp|mx8-nxp-bsp|mx9-nxp-bsp|${MACHINE})"
