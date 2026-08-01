DESCRIPTION = "ONLY OSS tool & packages for Hach's platform as common package group."

PACKAGE_ARCH = "${MACHINE_ARCH}"
inherit packagegroup
inherit features_check

# Manufacturing packages.
MFG_PKGS ?= ""
MFG_PKGS:append = " \
    python3-gpiod \
    python3-pyserial \
    python3-spidev \
    python3-pyusb \
    python3-protobuf \
    python3-pyzmq \
"

# Framebuffer packages.
FB_PKGS ?= ""
FB_PKGS:append = " \
    fbgrab \
    fbset \
"

# Must have packages for HACH's platform solution towards business logic development.
HACH_PKGS = " \
    sqlite3 \
    boost \
    protobuf \
    zeromq \
    udev-extraconf \
    vim \
    systemd-analyze \
    umtp \
    ${FB_PKGS} \
    ${MFG_PKGS} \
"

# Support for GStreamer.
USE_GSTREAMER_TOOLS = " \
    packagegroup-fsl-gstreamer1.0 \
    packagegroup-fsl-gstreamer1.0-full \
"
USE_GSTREAMER_TOOLS:qemuall = ""

# QT6 packages.
USE_QT6_PKGS ?= ""
USE_QT6_PKGS:append = " \
    packagegroup-qt6-essentials \
    packagegroup-qt6-imx \
"

# Add depends lists, if any.
RDEPENDS:${PN} = " \
    packagegroup-core-full-cmdline \
    \
    packagegroup-variscite-devel \
    packagegroup-variscite-swupdate \
    packagegroup-variscite-imx-security \
    \
    packagegroup-imx-tools-audio \
    \
    ${@bb.utils.contains('DISTRO_FEATURES', 'virtualization', 'packagegroup-variscite-imx-docker', '', d)} \
    ${@bb.utils.contains('DISTRO_FEATURES', 'systemd', 'systemd-analyze', '', d)} \
    \
    ${USE_QT6_PKGS} \
    ${USE_GSTREAMER_TOOLS} \
    ${HACH_PKGS} \
"
