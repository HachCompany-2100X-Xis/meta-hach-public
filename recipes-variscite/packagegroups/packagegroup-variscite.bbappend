# Additional development tools for Hach platform to be used for i.MX6UL based boards.
# libusb1/libevent are listed so their -dev packages are guaranteed in the Yocto SDK (image.bbclass does
# TOOLCHAIN_TARGET_TASK += "${PACKAGE_INSTALL}"), rather than relying on blogic still linking them.
# coreutils/sed/grep/procps/net-tools are listed to guarantee the GNU tools win update-alternatives (priority 100) over 
# the busybox applets (50), busybox sed/grep differ in regex and in-place behaviour.
RDEPENDS:${PN}-devel:append = " \
    libusb1 \
    libevent \
    libevent-pthreads \
    \
    htop \
    iftop \
    \
    tcpdump \
    rsync \
    strace \
    stress-ng \
    dosfstools \
    ltrace \
    \
    spitools \
    i2c-tools \
    net-tools \
    memtester \
    socat \
    evtest \
    \
    cpufrequtils \
    e2fsprogs-mke2fs \
    e2fsprogs-e2fsck \
    grep \
    sed \
    coreutils \
    gdb \
    gdbserver \
    procps \
    sysklogd \
    \
    ca-certificates \
    tzdata \
"

# Eclipse Target Communication Framework agent - an always-on remote process-control daemon,  Redundant for HEC
RDEPENDS:${PN}-devel:remove = " \
    tcf-agent \
"

RDEPENDS:${PN}-devel:remove:imxdrm = " \
    libdrm-tests \
"

RDEPENDS:${PN}-swupdate:remove = "\
    swupdate-www \
"
RDEPENDS:${PN}-swupdate:append = "\
    swupdate-client \
    swupdate-progress \
    swupdate-ipc \
"