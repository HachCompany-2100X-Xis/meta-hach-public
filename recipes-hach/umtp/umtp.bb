DESCRIPTION = "A recipe for building Lightweight Media Transfer Protocol (MTP) responder daemon for GNU/Linux."
#LICENSE = "GPLv3"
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

# Source directory where the code will be placed.
S = "${WORKDIR}/git"

inherit pkgconfig

# Set up USB PID per product
# TODO: Assign a unique USB PID for the r2503/Blackjack product via Hach USB VID/PID registry.
# Using r1701 PID (0x025C) as placeholder until a dedicated PID is assigned.
USB_PID = "0x025C"

# Enable syslog log prints
TARGET_CFLAGS += "-DUSE_SYSLOG"

# Create /opt directory for UMTP scripts installation.
FILES:${PN} += " \
    /opt/hach \
"

do_compile() {
    oe_runmake
}

do_install() {
    # Install umtprd.conf file in "/etc/umtprd/umtprd.conf", this file must be here for umtprd daemon to start properly.
    # substitute the per-product PID too.
    sed -i "s/@@USB_PID@@/${USB_PID}/" ${WORKDIR}/umtprd.conf
    install -D ${WORKDIR}/umtprd.conf ${D}${sysconfdir}/umtprd/umtprd.conf

    # Install compiled DAEMON file to /usr/bin
    install -D -m 0755 umtprd ${D}${bindir}/umtprd

    #Install other scripts in /opt/hach/bin
    install -D -m 0755 ${WORKDIR}/mtp-setup.sh ${D}/opt/hach/bin/mtp-setup.sh

    # Install systemd service
    install -D -m 0644 "${WORKDIR}/umtprd.service" "${D}${systemd_unitdir}/system/umtprd.service"
}
