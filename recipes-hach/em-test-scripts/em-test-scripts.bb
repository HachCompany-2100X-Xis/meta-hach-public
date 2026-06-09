SUMMARY = "EMC data integrity test scripts (PC stream + USB mass storage)"
DESCRIPTION = "Scripts that run on the SOM during EMC compliance testing. \
em_stream_server.py streams 1024-byte packets over TCP (PC side). \
em_storage_test.py writes/reads/verifies packets on a USB mass storage device. \
Both tests target immunity (data integrity under RF injection) and emissions \
(max USB bus activity). em_storage_test auto-starts via udev when a USB stick \
is inserted and stops cleanly when it is removed."
LICENSE = "CLOSED"

inherit systemd

SRC_URI = "file://em_stream_server.py \
           file://em_storage_test.py \
           file://lamp_toggle.sh \
           file://em-stream-server.service \
           file://em-storage-test@.service \
           file://90-em-storage-test.rules"

S = "${WORKDIR}"

# em-stream-server is statically enabled (starts at boot).
# em-storage-test@ is a template; it is demand-started by udev — do not
# statically enable it.
SYSTEMD_SERVICE:${PN} = "em-stream-server.service"
SYSTEMD_AUTO_ENABLE:${PN} = "enable"

RDEPENDS:${PN} += "bash python3-core"

do_install() {
    install -d ${D}/opt/hach/scripts
    install -m 0755 ${WORKDIR}/em_stream_server.py ${D}/opt/hach/scripts/em_stream_server.py
    install -m 0755 ${WORKDIR}/em_storage_test.py  ${D}/opt/hach/scripts/em_storage_test.py
    install -m 0755 ${WORKDIR}/lamp_toggle.sh      ${D}/opt/hach/scripts/lamp_toggle.sh

    install -d ${D}${systemd_system_unitdir}
    install -m 0644 ${WORKDIR}/em-stream-server.service   ${D}${systemd_system_unitdir}/em-stream-server.service
    install -m 0644 ${WORKDIR}/em-storage-test@.service   ${D}${systemd_system_unitdir}/em-storage-test@.service

    install -d ${D}${sysconfdir}/udev/rules.d
    install -m 0644 ${WORKDIR}/90-em-storage-test.rules   ${D}${sysconfdir}/udev/rules.d/90-em-storage-test.rules
}

FILES:${PN} += "/opt/hach/scripts/em_stream_server.py \
                /opt/hach/scripts/em_storage_test.py \
                /opt/hach/scripts/lamp_toggle.sh \
                ${systemd_system_unitdir}/em-stream-server.service \
                ${systemd_system_unitdir}/em-storage-test@.service \
                ${sysconfdir}/udev/rules.d/90-em-storage-test.rules"
