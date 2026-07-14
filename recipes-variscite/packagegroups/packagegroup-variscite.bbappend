# Additional development tools for Hach platform to be used for i.MX6UL based boards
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
    libgpiod \
    libgpiod-tools \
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
    quota \
"

# Remove unnecessary packages related to wireless
RDEPENDS:${PN}-devel:remove = " \
    bluealsa \
    iw \
    wpa-supplicant \
    wireless-regdb-static \
"

# Remove unnecessary packages related to DRM tests
RDEPENDS:${PN}-devel:remove:imxdrm = " \
    libdrm-tests \
"

# No need for WWW variant, Just simple swupdate.
RDEPENDS:${PN}-swupdate:remove = "\
    swupdate-www \
"
RDEPENDS:${PN}-swupdate:append = "\
    swupdate-client \
    swupdate-progress \
    swupdate-ipc \
"