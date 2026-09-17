# Hach custom distro based on NXP i.MX framebuffer backend for i.MX6ULL platforms.
#
# Distro inherits from fsl-imx-fb for framebuffer graphics support 'meta-imx/meta-imx-sdk/conf/distro/fsl-imx-fb.conf'
# (no X11/Wayland), suitable for i.MX6ULL non-wireless products.

# Base on the official NXP framebuffer distro config
#require ../meta-imx/meta-imx-sdk/conf/distro/fsl-imx-fb.conf

# Located in meta-imx/meta-imx-sdk/conf/distro/fsl-imx-fb.conf (from NXP fsl-sdk-release layer)
require conf/distro/fsl-imx-fb.conf

MACHINEOVERRIDES =. "hach-common:"

# Note: Keep the srong '=' assignment after above require fsl-imx-fb.conf, since it set the distro name with '=' to IMX
#       name, we want to override it with our custom distro name.
DISTRO = "${PROJECT}-sw"
DISTRO_NAME = "Hach Embedded Yocto"
DISTROOVERRIDES =. "${DISTRO}:"
DISTROOVERRIDES:append:qemuall = ":${DISTRO}-qemu"

# Remove base features not needed for Hach Embedded Yocto for i.MX6ULL non-wireless, non-gpu Variscite system on module.
DISTRO_FEATURES:remove = " vulkan bluetooth wifi 3g nfc pcmcia pci"

# Default extra distro features.
DISTRO_FEATURES:append = " ext4"

GRAPHICAL_BACKEND = "${@ \
    bb.utils.contains('DISTRO_FEATURES', 'wayland', 'Wayland', \
        bb.utils.contains('DISTRO_FEATURES', 'x11', 'X11', \
            bb.utils.contains('DISTRO_FEATURES', 'xwayland', 'XWayland (compatibility)', \
                'Framebuffer (fbdev)', d), d), d)}"

# Default SDK path suffix.
SDK_VENDOR = "-${PROJECT}sdk"
TARGET_VENDOR = "-hach"
SDKPATHINSTALL = "/opt/hachdev/sdk/${PROJECT}/target"

# Use latest libgpiod version 2.1.% instead of 1.6.4, which is default set by Variscite.
PREFERRED_VERSION_libgpiod:qemuall = "2.1.2"
PREFERRED_VERSION_libgpiod:var-som = "2.1.2"

# Use the non-imx version of QEMU, since the imx one fails to build on the host
PREFERRED_VERSION_qemu-system-native:qemuall = "8.2.7"

# Use latest libharu recipe from meta-hach-public, Old version 2.4.4 is available from poly but we'll use our latest.
PREFERRED_VERSION_libharu:var-som = "2.4.6"
PREFERRED_VERSION_libharu:qemuall = "2.4.6"

# Override: Disable examples for some QT packages
PACKAGECONFIG:remove:class-target:pn-qtbase        = " examples"
PACKAGECONFIG:remove:class-target:pn-qtdeclarative = " examples"
PACKAGECONFIG:remove:class-target:pn-qtquick3d     = " examples"
PACKAGECONFIG:remove:class-target:pn-qtwebengine   = " examples"

# Include a /etc/buildinfo file on the rootfs with build info (eg. image name). Additional variables can be added below.
INHERIT += "image-buildinfo"
IMAGE_BUILDINFO_VARS:append = " DATETIME DISTRO_NAME DISTRO_VERSION DISTROOVERRIDES MACHINEOVERRIDES"
IMAGE_BUILDINFO_VARS:append = " MACHINE TUNE_PKGARCH TUNE_FEATURES TARGET_FPU"
IMAGE_BUILDINFO_VARS:append = " MACHINE_FEATURES DISTRO_FEATURES COMMON_FEATURES IMAGE_FEATURES"
IMAGE_BUILDINFO_VARS:append = " INIT_MANAGER GRAPHICAL_BACKEND"
IMAGE_BUILDINFO_VARS:append = " IMAGE_BASENAME"

# Include special dev-only (no runtime) packages in the SDK
TOOLCHAIN_TARGET_TASK:append = " \
    cppzmq-dev \
    valijson-dev \
    protobuf-staticdev \
    googletest-staticdev \
    qrencode-dev \
    magic_enum-dev \
    swupdate-dev \
    etl-dev \
    sqlitecpp-dev \
    sqlitecpp-staticdev \
    libharu-dev \
"

# Include build-time dependencies for Hach software in the SDK
TOOLCHAIN_HOST_TASK:append = " \
    nativesdk-make \
    \
    nativesdk-protobuf-dev \
    nativesdk-protobuf-staticdev \
    nativesdk-protobuf-compiler \
    \
    nativesdk-googletest-dev \
    nativesdk-googletest-staticdev \
    \
    nativesdk-qrencode \
    \
    nativesdk-clang-tools \
    nativesdk-clang-format \
    nativesdk-clang-tidy \
    \
    nativesdk-magic_enum-dev \
    \
    nativesdk-python3 \
    nativesdk-python3-openpyxl \
    nativesdk-python3-protobuf \
"

# SBOM (Software Bill of Materials) generation [https://github.com/HachCompany-Common/meta-cyclonedx/tree/scarthgap]
# Minimal config: https://github.com/HachCompany-Common/meta-cyclonedx/tree/scarthgap#minimal-configuration-example
INHERIT += "cyclonedx-export"
CYCLONEDX_SPEC_VERSION = "1.6"
CYCLONEDX_RUNTIME_PACKAGES_ONLY = "1"
CYCLONEDX_ADD_COMPONENT_SCOPES = "0"
CYCLONEDX_ADD_VULN_TIMESTAMPS = "0"
CYCLONEDX_ADD_COMPONENT_LICENSES = "0"

# Bitbake command line variables to allow CI to control the build parameters.
BLOGIC_BRANCH ??= "develop"
BLOGIC_COMMIT ??= "${AUTOREV}"

# Show FW_BRANCH and FW_COMMIT to bitbake stdout on console (TODO: remove this once we have a better way to show this)
BUILDCFG_VARS:append = " \
    BLOGIC_BRANCH \
    BLOGIC_COMMIT \
"
