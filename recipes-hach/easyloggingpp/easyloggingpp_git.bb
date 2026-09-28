LICENSE = "MIT"
LIC_FILES_CHKSUM = "file://LICENSE;md5=a5579a1688435c42607edb4b751495bf"

SRC_URI = "git://github.com/HachCompany-HQSeries/easyloggingpp.git;protocol=https;branch=master"

PV = "9.97.1+git${SRCPV}"
SRCREV = "666795089718122de1ebf08ebd1c10e7814cadfe"

inherit cmake

CXXFLAGS:append = " \
    -DELPP_SYSLOG \
    -DELPP_DISABLE_PERFORMANCE_TRACKING \
    -DELPP_THREAD_SAFE \
"

# Build the static lib so we can link with other recipes
EXTRA_OECMAKE = "-Dbuild_static_lib=on"

# Sources declare cmake_minimum_required(VERSION 2.8.7); CMake 4 removed support for < 3.5.
EXTRA_OECMAKE += "-DCMAKE_POLICY_VERSION_MINIMUM=3.5"
