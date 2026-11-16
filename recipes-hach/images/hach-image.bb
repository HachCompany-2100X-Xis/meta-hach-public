SUMMARY = "Hach Image with ONLY OSS (Open Source Software)."
DESCRIPTION = "Hach Image with ONLY OSS (Open Source Software)."

inherit core-image
inherit populate_sdk_qt6

CONFLICT_DISTRO_FEATURES = "directfb"

CORE_IMAGE_EXTRA_INSTALL += " \
    packagegroup-hach \
"

IMAGE_FEATURES += " \
    package-management \
    splash \
    ssh-server-openssh \
    hwcodecs \
    allow-root-login \
    bash-completion-pkgs \
    tools-debug \
"

IMAGE_INSTALL += " \
    u-boot-variscite \
"

# Its eMMC SKU i.MX6ULL SOM
IMAGE_FSTYPES:remove = "ubi multiubi"

# '-f' keeps this re-runnable: do_image can execute against a rootfs a previous do_image already stripped, leaving the
# glob unexpanded and nothing to remove.
systemd_disable_vt () {
    rm -f ${IMAGE_ROOTFS}${sysconfdir}/systemd/system/getty.target.wants/getty@tty*.service
}

IMAGE_PREPROCESS_COMMAND:append = " ${@ 'systemd_disable_vt;' \
    if bb.utils.contains('DISTRO_FEATURES', 'systemd', True, False, d) \
        and bb.utils.contains('USE_VT', '0', True, False, d) else ''} "

# The tar, and for a read-only root the raw image (recovery SD) and its zstd copy (.swu).
HACH_IMAGE_LINK_TYPES = "tar.zst ${@bb.utils.contains('DISTRO_FEATURES', 'hach-rofs', \
    '${HACH_ROFS_FSTYPE} ${HACH_ROFS_FSTYPE}.zst', '', d)}"

# hach-recovery-image requires this file (var-recovery); the links are only for hach-image.
IMAGE_POSTPROCESS_COMMAND += "${@'fix_filename' if d.getVar('PN') == 'hach-image' else ''}"
fix_filename(){
    # Names the swupdate and recovery recipes look for.
    for t in ${HACH_IMAGE_LINK_TYPES}; do
        ln -f -s ${DEPLOY_DIR_IMAGE}/${PN}-${PROJECT}.rootfs.$t ${DEPLOY_DIR_IMAGE}/${PN}-${MACHINE}.rootfs.$t
    done

    # Product-named copies of this build's WIC image, made in IMGDEPLOYDIR so they are deployed (and cleaned) with it.
    # Hard links: no extra space, and CI archives real files, where a symlink would be archived as an empty file.
    for t in wic wic.zst wic.bmap; do
        ln -f ${IMGDEPLOYDIR}/${IMAGE_NAME}.$t \
            ${IMGDEPLOYDIR}/${HACH_PRODUCT_IMAGE_NAME}_${HACH_PRODUCT_IMAGE_VERSION}.$t
    done
}
