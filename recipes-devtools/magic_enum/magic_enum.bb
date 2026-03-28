SUMMARY = "Header-only C++17 library provides static reflection for enums."
DESCRIPTION = "Static reflection for enums in C++17, work with any enum type without any macro or boilerplate code."

LICENSE = "MIT"
LIC_FILES_CHKSUM = "file://LICENSE;md5=7e7717cf723eb72f57e80fdb651cb318"

PN = "magic_enum"
SRC_URI = "git://github.com/HachCompany-Common/magic_enum.git;branch=master;protocol=https"
SRCREV = "7d87efb4a3dddbbe8caa9ca14eff05ede1102ab8"

inherit gitsha pkgconfig cmake
DEPENDS += "cmake"

S = "${WORKDIR}/git"

EXTRA_OECMAKE += "\
    -DMAGIC_ENUM_OPT_INSTALL=ON \
    -DMAGIC_ENUM_OPT_BUILD_EXAMPLES=OFF \
    -DMAGIC_ENUM_OPT_BUILD_TESTS=OFF \
"

FILES_${PN} += "${includedir} ${libdir}/cmake"
BBCLASSEXTEND = "native nativesdk"
