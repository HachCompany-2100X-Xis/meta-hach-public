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

# Version - v1.8.1+ (umtprd-1.8.1-60-g486d736). 1.3.6+ reports size changes (IN_MODIFY) and 1.5.1+ renames
# (IN_MOVED_*); 0.14.1 announced a file once at creation, so a PC saw exports at 0 bytes (BLKJK-350). 486d736 also
# re-reads the size on IN_MODIFY, so a file that grows while the PC is connected is not served truncated.
# https://github.com/HachCompany-HQSeries/uMTP-Responder/commit/486d736ed9190b3f38df08be9a161ba51ab3de92
SRCREV = "486d736ed9190b3f38df08be9a161ba51ab3de92"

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
    # LDFLAGS on the command line replaces the Makefile's, which add -s (strip) on non-DEBUG builds and fail the
    # already-stripped QA check; Yocto strips into -dbg itself. Keep the libraries the Makefile would have added.
    oe_runmake LDFLAGS="${LDFLAGS} -lpthread -lrt"
}

do_install() {
    # Placeholders are filled into ${D} rather than with sed -i, so a changed HACH_*_DIR is never lost to a template
    # already substituted by an earlier run. umtprd only reads /etc/umtprd/umtprd.conf; link it to the copy
    # mtp-setup.sh renders in /run from this template.
    install -d ${D}${datadir}/umtprd
    sed -e "s|@@USB_PID@@|${USB_PID}|" -e "s|@@HACH_USER_DIR@@|${HACH_USER_DIR}|g" \
        ${UNPACKDIR}/umtprd.conf > ${D}${datadir}/umtprd/umtprd.conf
    chmod 0644 ${D}${datadir}/umtprd/umtprd.conf
    install -d ${D}${sysconfdir}/umtprd
    ln -sf /run/umtprd/umtprd.conf ${D}${sysconfdir}/umtprd/umtprd.conf

    # Install compiled DAEMON file to /usr/bin
    install -D -m 0755 umtprd ${D}${bindir}/umtprd

    #Install other scripts in /opt/hach/bin
    install -D -m 0755 ${UNPACKDIR}/mtp-setup.sh ${D}/opt/hach/bin/mtp-setup.sh

    # Install systemd service
    install -d ${D}${systemd_unitdir}/system
    sed -e "s|@@HACH_USER_DIR@@|${HACH_USER_DIR}|g" -e "s|@@HACH_DATA_DIR@@|${HACH_DATA_DIR}|g" \
        ${UNPACKDIR}/umtprd.service > ${D}${systemd_unitdir}/system/umtprd.service
    chmod 0644 ${D}${systemd_unitdir}/system/umtprd.service
}

# Create /opt directory for UMTP scripts installation.
FILES:${PN} += " \
    /opt/hach \
    ${datadir}/umtprd \
"
