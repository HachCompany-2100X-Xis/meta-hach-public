# Automount only removable media; the system disk is mounted from fstab.

# Uses HACH_* machine variables, so build per machine (meta-imx's i.MX6 override would win over a plain assignment).
PACKAGE_ARCH = "${MACHINE_ARCH}"
PACKAGE_ARCH:mx6-nxp-bsp = "${MACHINE_ARCH}"

do_install:append() {
    # mount.sh costs 0.1-0.2 s per call even for ignored devices, so run it only for removable media, or not at all.
    rules=${D}${sysconfdir}/udev/rules.d/automount.rules
    if [ -n "${HACH_AUTOMOUNT_DEVICES}" ]; then
        sed -i 's#^SUBSYSTEM=="block", #SUBSYSTEM=="block", KERNEL=="${HACH_AUTOMOUNT_DEVICES}", #' $rules
        grep -qF 'KERNEL=="${HACH_AUTOMOUNT_DEVICES}"' $rules || bbfatal "automount.rules: rule not restricted"
    else
        sed -i 's#^SUBSYSTEM=="block", #\#&#' $rules
    fi

    # Harden removable media. systemd-mount keeps only the last -o, so add the options to each one (vfat has two).
    script=${D}${sysconfdir}/udev/scripts/mount.sh
    sed -i -e 's#-o silent"#-o silent,${HACH_AUTOMOUNT_OPTS}"#' -e 's#-o umask=#-o ${HACH_AUTOMOUNT_OPTS},umask=#' $script
    [ "$(grep -cF -- '${HACH_AUTOMOUNT_OPTS}' $script)" -eq 4 ] || bbfatal "mount.sh: mount options not applied"

    # Never automount the system disk, even if HACH_AUTOMOUNT_DEVICES is widened (prefix match).
    echo "/dev/${HACH_SYSTEM_DISK}" > ${D}${sysconfdir}/udev/mount.ignorelist.d/hach-system-disk
}

FILES:${PN}-automount += "${sysconfdir}/udev/mount.ignorelist.d/hach-system-disk"
CONFFILES:${PN}-automount += "${sysconfdir}/udev/mount.ignorelist.d/hach-system-disk"

# Upstream's postinst adds MountFlags=shared to systemd-udevd.service so plain mounts from udev escape its private
# namespace. Obsolete here: udevd has PrivateMounts=no and mount.sh uses systemd-mount (PID 1 mounts). Don't edit it.
pkg_postinst:${PN}-automount () {
    :
}
