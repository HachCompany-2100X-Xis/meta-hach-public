DESCRIPTION = "ONLY OSS tool & packages for Hach's platform as common package group."

PACKAGE_ARCH = "${MACHINE_ARCH}"
inherit packagegroup

MFG_PKGS ?= ""
MFG_PKGS:append = " \
    python3-gpiod \
    python3-pyserial \
    python3-spidev \
    python3-pyusb \
    python3-protobuf \
    python3-pyzmq \
    python3-cryptography \
"

FB_PKGS ?= ""
FB_PKGS:append = " \
    fbgrab \
    fbset \
"

HACH_PKGS = " \
    sqlite3 \
    boost \
    protobuf \
    zeromq \
    udev-extraconf \
    vim-tiny \
    umtp \
    ${FB_PKGS} \
    ${MFG_PKGS} \
"

USE_QT6_PKGS ?= ""
USE_QT6_PKGS:append = " \
    packagegroup-qt6-essentials \
    packagegroup-qt6-imx \
"

RDEPENDS:${PN} = " \
    packagegroup-core-full-cmdline \
    \
    packagegroup-variscite-devel \
    packagegroup-variscite-swupdate \
    packagegroup-variscite-imx-security \
    \
    ${@bb.utils.contains('DISTRO_FEATURES', 'virtualization', 'packagegroup-variscite-imx-docker', '', d)} \
    ${@bb.utils.contains('DISTRO_FEATURES', 'systemd', 'systemd-analyze', '', d)} \
    \
    ${USE_QT6_PKGS} \
    ${HACH_PKGS} \
"
