SUMMARY = "Configure USB NCM static IP on usb0 at boot"
DESCRIPTION = "Oneshot systemd service that assigns 192.168.7.2/24 to usb0 \
after mtp-setup configures the USB gadget NCM function."
LICENSE = "CLOSED"

inherit systemd

SYSTEMD_SERVICE:${PN} = "usb-ncm-ip.service"
SYSTEMD_AUTO_ENABLE = "enable"

SRC_URI = "file://usb-ncm-ip.service"

S = "${WORKDIR}"

do_install() {
    install -d ${D}${systemd_system_unitdir}
    install -m 0644 ${WORKDIR}/usb-ncm-ip.service ${D}${systemd_system_unitdir}/
}

FILES:${PN} = "${systemd_system_unitdir}/usb-ncm-ip.service"
