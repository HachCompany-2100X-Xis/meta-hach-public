SUMMARY = "Embedded Template Library (ETL)"
LICENSE = "MIT"

inherit cmake

SRC_URI = "git://github.com/HachCompany-Common/etl.git;protocol=https;branch=20.45.0_hach"

SRCREV = "${AUTOREV}"

S = "${WORKDIR}/git"
LIC_FILES_CHKSUM = "file://${S}/LICENSE;md5=5a9126e7f56a0cf3247050de7f10d0f4"

# Ensure the .cmake files end up in the dev package too, not the main package
FILES:${PN}-dev += "${datadir}/${PN}/*"
