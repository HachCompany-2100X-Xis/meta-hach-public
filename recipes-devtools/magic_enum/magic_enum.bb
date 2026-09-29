SUMMARY = "Header-only C++17 library provides static reflection for enums."
DESCRIPTION = "Static reflection for enums in C++17, work with any enum type without any macro or boilerplate code."

LICENSE = "MIT"
LIC_FILES_CHKSUM = "file://LICENSE;md5=4469d371e1d5d751c951131f736253c3"

PN = "magic_enum"
SRC_URI = "git://github.com/HachCompany-Common/magic_enum.git;branch=master;protocol=https"
SRCREV = "ccb76393f9abecc2cbcd47f8b2d2f6760a3d9a4a"

inherit gitsha pkgconfig cmake
DEPENDS += "cmake"

EXTRA_OECMAKE += "\
    -DMAGIC_ENUM_OPT_INSTALL=ON \
    -DMAGIC_ENUM_OPT_BUILD_EXAMPLES=OFF \
    -DMAGIC_ENUM_OPT_BUILD_TESTS=OFF \
"

FILES_${PN} += "${includedir} ${libdir}/cmake"
BBCLASSEXTEND = "native nativesdk"
