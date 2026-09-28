FILESEXTRAPATHS:prepend := "${THISDIR}/${PN}:"

SRC_URI += " \
    file://custom-aliases.sh \
"

do_install:append() {
    install -d ${D}${sysconfdir}/profile.d
    install -m 0755 ${UNPACKDIR}/custom-aliases.sh ${D}${sysconfdir}/profile.d/
}
