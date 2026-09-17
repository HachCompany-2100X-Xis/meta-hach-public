DESCRIPTION = "Hach bootable recovery SD card image used for installing image on the eMMC or NAND."
LICENSE = "MIT"
SUMMARY = "Hach SD recovery/install image"

# Set the actual rootfs image recipe for var-recovery.bbclass
VAR_RECOVERY_SD_IMAGE = "recipes-hach/images/hach-image.bb"

# Set the name of the rootfs image
VAR_RECOVERY_TARGET_ROOTFS = "hach-image"


VAR_RECOVERY_DEPENDS_IMX6_7 = "u-boot"
VAR_RECOVERY_DEPENDS_IMX8_9 = "imx-boot"

VAR_RECOVERY_DEPENDS:mx6-nxp-bsp = "${VAR_RECOVERY_DEPENDS_IMX6_7}"
VAR_RECOVERY_DEPENDS:mx7-nxp-bsp = "${VAR_RECOVERY_DEPENDS_IMX6_7}"
VAR_RECOVERY_DEPENDS:mx8-nxp-bsp = "${VAR_RECOVERY_DEPENDS_IMX8_9}"
VAR_RECOVERY_DEPENDS:mx9-nxp-bsp = "${VAR_RECOVERY_DEPENDS_IMX8_9}"

VAR_RECOVERY_IMAGES_IMX6_7 = " \
    ${IMAGE_BOOT_FILES} \
    SPL-nand \
    SPL-sd \
    u-boot.img-sd \
    u-boot.img-nand \
"

VAR_RECOVERY_IMAGES_IMX8_9 = "imx-boot"

VAR_RECOVERY_IMAGES:mx6-nxp-bsp = "${VAR_RECOVERY_IMAGES_IMX6_7}"
VAR_RECOVERY_IMAGES:mx7-nxp-bsp = "${VAR_RECOVERY_IMAGES_IMX6_7}"

VAR_RECOVERY_IMAGES:mx8-nxp-bsp = "${VAR_RECOVERY_DEPENDS_IMX8_9}"
VAR_RECOVERY_IMAGES:mx9-nxp-bsp = "${VAR_RECOVERY_DEPENDS_IMX8_9}"

# The file must then be renamed to follow the install_yocto.sh standard name.
VAR_RECOVERY_IMAGE_RENAME[imx-boot] = "imx-boot-sd.bin"

# set the root password to "hach123"
PASSWORD = "\$5\$GkztQHVEBjUem48j\$6no/usSvMi3dMZldtw96gVNJmT2/9cHy/SkMlgHZvZ8"
inherit extrausers
EXTRA_USERS_PARAMS = "\
    usermod -p '${PASSWORD}' root; \
"

# Use the var-recovery bbclass
inherit var-recovery

# Install Android files for mx8 machines
IMAGE_INSTALL:append:mx8-nxp-bsp = " \
    ${@bb.utils.contains('DISTRO', 'fsl-imx-xwayland', 'var-install-android', '', d)} \
"

# Install Android files for var-som-mx6
IMAGE_INSTALL:append:var-som-mx6 = " \
    ${@bb.utils.contains('DISTRO', 'fsl-imx-xwayland', 'var-install-android', '', d)} \
"

# var-recovery can install to NAND, but it is too big to be installed on NAND
IMAGE_FSTYPES:remove = " ubi multiubi"

# Ensure we have the non-busybox version of tar, since install_yocto.sh depends on it.
IMAGE_INSTALL:append = " tar"

# The version string appenended to the image name, just before the .wic.zst extension. By default it's a timestamp,
# instead use the local.conf supplied version and build number so things are more clear.
IMAGE_VERSION_SUFFIX = "-${IMAGE_VERSION}.${IMAGE_BUILD_NUMBER}"

# Skipping the export also avoids colliding with hach-image over the shared cyclonedx-export deploy directory.
ROOTFS_POSTUNINSTALL_COMMAND:remove = "do_export_cyclonedx;"
do_deploy_cyclonedx[dirs] = "${CYCLONEDX_TMP_EXPORT_DIR}"

COMPATIBLE_MACHINE = "(mx6-nxp-bsp|mx7-nxp-bsp|mx8-nxp-bsp|mx9-nxp-bsp|${MACHINE})"
