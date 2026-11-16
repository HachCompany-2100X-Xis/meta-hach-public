SUMMARY = "Hach Image with ONLY OSS (Open Source Software)."
DESCRIPTION = "Hach Image with ONLY OSS (Open Source Software)."

inherit core-image
inherit populate_sdk_qt6
inherit ${@bb.utils.contains('DISTRO_FEATURES', 'hach-rofs', 'hach-rofs', '', d)}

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

IMAGE_POSTPROCESS_COMMAND += "fix_filename"
fix_filename(){
    ln -f -s ${DEPLOY_DIR_IMAGE}/${PN}-${PROJECT}.rootfs.tar.zst ${DEPLOY_DIR_IMAGE}/${PN}-${MACHINE}.rootfs.tar.zst
}
