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

# Add Hach read-only filesystem configuration as part of the distro setup.
require conf/distro/include/hach-rofs.inc

# CRA access control (signed tokens instead of shared keys and passwords), off unless a product turns it on.
require conf/distro/include/hach-cra.inc

# Name of delivered images: <name>_<version>.swu/.wic.zst and <name>-Recovery_<version>.wic.zst. A product distro conf
# sets its own.
HACH_PRODUCT_IMAGE_NAME ??= "hach-image-${PROJECT}"
HACH_PRODUCT_IMAGE_VERSION = "${IMAGE_VERSION}.${IMAGE_BUILD_NUMBER}"

# Remove base features not needed for Hach Embedded Yocto for i.MX6ULL non-gpu Variscite system on module.
DISTRO_FEATURES:remove = " 3g nfc pcmcia pci"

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
SDKPATHINSTALL = "/opt/hachdev/sdk/hec/${PROJECT}/target"

# Track the libgpiod v2 API rather than a specific patch release.
PREFERRED_VERSION_libgpiod:qemuall = "2.%"
PREFERRED_VERSION_libgpiod:var-som = "2.%"

# Use the non-imx version of QEMU, since the imx one fails to build on the host. Must be an exact version: a '10.%'
# wildcard would also match meta-imx's 10.2.5.imx and win on version comparison.
PREFERRED_VERSION_qemu-system-native:qemuall = "10.2.0"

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

# Software Bill of Materials (SBOM) configuration for CycloneDX
# - [https://github.com/HachCompany-Common/meta-cyclonedx/tree/wrynose]
# Minimal config: https://github.com/HachCompany-Common/meta-cyclonedx/blob/wrynose/README.md#minimal-sbom-configuration
INHERIT += "cyclonedx-export"
CYCLONEDX_EXPORT_DIR = "${DEPLOY_DIR}/${PN}/cyclonedx-export"
CYCLONEDX_SPEC_VERSION = "1.6"
CYCLONEDX_RUNTIME_PACKAGES_ONLY = "1"
CYCLONEDX_ADD_VULN_TIMESTAMPS = "1"
CYCLONEDX_ADD_COMPONENT_SCOPES = "0"
CYCLONEDX_ADD_COMPONENT_LICENSES = "1"
CYCLONEDX_IMAGE_VERSION = "${IMAGE_VERSION}.${IMAGE_BUILD_NUMBER}"
CYCLONEDX_EXPORT_SBOM = "bom.json"
CYCLONEDX_EXPORT_VEX = "vex.json"

# These are static or header-only, so they produce no rootfs package and CYCLONEDX_RUNTIME_PACKAGES_ONLY drops them,
# even though their code is linked into the shipped blogic binary. googletest is deliberately absent (test-only).
CYCLONEDX_EXTRA_RUNTIME_RECIPES = "magic_enum sqlitecpp valijson etl"

# Still uncovered: simdjson and json_struct are vendored under hec_fw/*/3rd_party with no recipe, so Yocto cannot see
# them. Closing that needs CYCLONEDX_EXTRA_BOM_FILES from a recipe-generated document.

# Marks kernel CVEs whose affected files were never compiled as not_affected, which is most of them. Off by default
# here because it clones CVEProject/cvelistV5 at AUTOREV on every build - enable in CI/release builds only.
#CYCLONEDX_VEX_ADD_KERNEL_CVE = "1"

# Default "1" splits "A AND B" into separate licence entries, which DependencyTrack may read as alternatives rather
# than combined obligations (DT issue #170). 64 components here are affected. Set to "0" once confirmed against DT.
#CYCLONEDX_SPLIT_LICENSE_EXPRESSIONS = "0"

# CycloneDX above is our SBOM of record, so drop Yocto's own SPDX generator. Uncomment to generate Yocto SPDX 3.0 & VEX
# alongside (or instead of) CycloneDX.
INHERIT:remove = "create-spdx"
#INHERIT += "create-spdx-3.0"
#INHERIT += "vex"

# Bitbake command line variables to allow CI to control the build parameters.
BLOGIC_BRANCH ??= "develop"
BLOGIC_COMMIT ??= "${AUTOREV}"

# Show FW_BRANCH and FW_COMMIT to bitbake stdout on console (TODO: remove this once we have a better way to show this)
BUILDCFG_VARS:append = " \
    BLOGIC_BRANCH \
    BLOGIC_COMMIT \
"

# Shown in the bitbake build configuration banner and in /etc/buildinfo.
HACH_ROOTFS_MODE = "${@bb.utils.contains('DISTRO_FEATURES', 'hach-rofs', 'RO (${HACH_ROFS_FSTYPE})', 'RW (ext4)', d)}"
BUILDCFG_VARS:append = " \
    HACH_ROOTFS_MODE \
    HACH_PRODUCT_IMAGE_NAME \
"
IMAGE_BUILDINFO_VARS:append = " HACH_ROOTFS_MODE"
