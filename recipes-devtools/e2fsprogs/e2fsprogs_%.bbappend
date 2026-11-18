# Ship /etc/e2fsck.conf with broken_system_clock = 1, so a clock that restarts in the past after a power loss doesn't
# force a full fsck at boot. Packaged with e2fsck itself, so it is present wherever e2fsck is installed.
FILESEXTRAPATHS:prepend := "${THISDIR}/${PN}:"

SRC_URI += " \
    file://e2fsck.conf \
"

do_install:append() {
    install -D -m 0644 ${UNPACKDIR}/e2fsck.conf ${D}${sysconfdir}/e2fsck.conf
}

# Spelled out, not ${PN}-e2fsck: oe-core sets the literal FILES:e2fsprogs-e2fsck, and a ${PN} key would replace it.
FILES:e2fsprogs-e2fsck += "${sysconfdir}/e2fsck.conf"
CONFFILES:e2fsprogs-e2fsck += "${sysconfdir}/e2fsck.conf"
