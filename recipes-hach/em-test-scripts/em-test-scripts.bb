SUMMARY = "EMC data integrity test server script"
DESCRIPTION = "TCP stream server that runs on the SOM during EMC compliance testing. \
Streams 1024-byte packets (seq + 0xA5 payload + CRC32) at maximum rate for \
immunity (data integrity under RF injection) and emissions (max USB bus activity) tests."
LICENSE = "CLOSED"

SRC_URI = "file://em_stream_server.py"

S = "${WORKDIR}"

do_install() {
    install -d ${D}/opt/hach/scripts
    install -m 0755 ${WORKDIR}/em_stream_server.py ${D}/opt/hach/scripts/em_stream_server.py
}

FILES:${PN} = "/opt/hach/scripts/em_stream_server.py"
