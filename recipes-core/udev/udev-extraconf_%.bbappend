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

    # Never automount the system disk, even if HACH_AUTOMOUNT_DEVICES is widened (prefix match).
    echo "/dev/${HACH_SYSTEM_DISK}" > ${D}${sysconfdir}/udev/mount.ignorelist.d/hach-system-disk
}

FILES:${PN}-automount += "${sysconfdir}/udev/mount.ignorelist.d/hach-system-disk"
CONFFILES:${PN}-automount += "${sysconfdir}/udev/mount.ignorelist.d/hach-system-disk"
