SUMMARY = "EMC data integrity test server script"
DESCRIPTION = "TCP stream server that runs on the SOM during EMC compliance testing. \
Streams 1024-byte packets (seq + 0xA5 payload + CRC32) at maximum rate for \
immunity (data integrity under RF injection) and emissions (max USB bus activity) tests."
LICENSE = "CLOSED"

inherit systemd

SRC_URI = "file://em_stream_server.py \
           file://lamp_toggle.sh \
           file://em-stream-server.service"

S = "${WORKDIR}"

SYSTEMD_SERVICE:${PN} = "em-stream-server.service"
SYSTEMD_AUTO_ENABLE:${PN} = "enable"

do_install() {
    install -d ${D}/opt/hach/scripts
    install -m 0755 ${WORKDIR}/em_stream_server.py ${D}/opt/hach/scripts/em_stream_server.py
    install -m 0755 ${WORKDIR}/lamp_toggle.sh      ${D}/opt/hach/scripts/lamp_toggle.sh

    install -d ${D}${systemd_system_unitdir}
    install -m 0644 ${WORKDIR}/em-stream-server.service ${D}${systemd_system_unitdir}/em-stream-server.service
}

FILES:${PN} += "/opt/hach/scripts/em_stream_server.py \
                /opt/hach/scripts/lamp_toggle.sh \
                ${systemd_system_unitdir}/em-stream-server.service"
