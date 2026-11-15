DESCRIPTION = "A recipe for building Lightweight Media Transfer Protocol (MTP) responder daemon for GNU/Linux."
LICENSE = "GPL-3.0-only"
LIC_FILES_CHKSUM = "file://LICENSE;md5=d32239bcb673463ab874e80d47fae504"

# Location of source code and artifacts used by this recipe from HACH forked address mentioned below.
SRC_URI = " \
    git://github.com/HachCompany-HQSeries/uMTP-Responder.git;branch=master;protocol=https \
    file://umtprd.conf \
    file://mtp-setup.sh \
    file://umtprd.service \
"

# Version - v0.14.1
# https://github.com/HachCompany-HQSeries/uMTP-Responder/commit/78d244b30dd4c2a8f04a86a92f9ec51cf08756e6
SRCREV = "78d244b30dd4c2a8f04a86a92f9ec51cf08756e6"

# Configure the systemd service.
inherit systemd
SYSTEMD_SERVICE:${PN} = "umtprd.service"
SYSTEMD_AUTO_ENABLE:${PN} = "enable"

# disable service on qemu images to avoid errors due to missing kernel modules
SYSTEMD_AUTO_ENABLE:${PN}:qemuall = "disable"

inherit pkgconfig

# mtp-setup.sh is a bash script (uses [[ ]], functions, strict mode).
RDEPENDS:${PN} += "bash"

# Set up USB PID per product
USB_PID = "0x025D"

# Enable syslog log prints
TARGET_CFLAGS += "-DUSE_SYSLOG"

do_compile() {
    oe_runmake
}

do_install() {
    # umtprd only reads /etc/umtprd/umtprd.conf; link it to the copy mtp-setup.sh renders in /run from this template.
    sed -i "s/@@USB_PID@@/${USB_PID}/" ${UNPACKDIR}/umtprd.conf
    install -D -m 0644 ${UNPACKDIR}/umtprd.conf ${D}${datadir}/umtprd/umtprd.conf
    install -d ${D}${sysconfdir}/umtprd
    ln -sf /run/umtprd/umtprd.conf ${D}${sysconfdir}/umtprd/umtprd.conf

    # Install compiled DAEMON file to /usr/bin
    install -D -m 0755 umtprd ${D}${bindir}/umtprd

    #Install other scripts in /opt/hach/bin
    install -D -m 0755 ${UNPACKDIR}/mtp-setup.sh ${D}/opt/hach/bin/mtp-setup.sh

    # Install systemd service
    install -D -m 0644 "${UNPACKDIR}/umtprd.service" "${D}${systemd_unitdir}/system/umtprd.service"
}

# Create /opt directory for UMTP scripts installation.
FILES:${PN} += " \
    /opt/hach \
    ${datadir}/umtprd \
"
