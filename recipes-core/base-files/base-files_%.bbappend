FILESEXTRAPATHS:prepend := "${THISDIR}/${PN}:"

SRC_URI += " \
    file://custom-aliases.sh \
"

do_install:append() {
    install -d ${D}${sysconfdir}/profile.d
    install -m 0755 ${UNPACKDIR}/custom-aliases.sh ${D}${sysconfdir}/profile.d/

    # Data/user partitions from fstab instead of udev automount: faster boot, hardened options. Device paths, not
    # LABEL=, so the inactive root bank is never picked up.
    cat >> ${D}${sysconfdir}/fstab <<EOF

/dev/${HACH_SYSTEM_DISK}p${HACH_DATA_PART}  ${HACH_DATA_DIR}  ext4  ${HACH_DATA_MOUNT_OPTS}  0  2
/dev/${HACH_SYSTEM_DISK}p${HACH_USER_PART}  ${HACH_USER_DIR}  ext4  ${HACH_USER_MOUNT_OPTS}  0  2
EOF
}
