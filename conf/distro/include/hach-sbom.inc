# Software Bill of Materials (SBOM) configuration for CycloneDX
# - [https://github.com/HachCompany-Common/meta-cyclonedx/tree/wrynose-hach]
# Minimal config: https://github.com/HachCompany-Common/meta-cyclonedx/blob/wrynose-hach/README.md#minimal-sbom-configuration
INHERIT += "cyclonedx-export"
CYCLONEDX_EXPORT_DIR = "${DEPLOY_DIR}/${PN}/cyclonedx-export"
CYCLONEDX_SPEC_VERSION = "1.6"
CYCLONEDX_RUNTIME_PACKAGES_ONLY = "1"
CYCLONEDX_ADD_VULN_TIMESTAMPS = "1"
CYCLONEDX_ADD_COMPONENT_SCOPES = "0"
CYCLONEDX_ADD_COMPONENT_LICENSES = "1"
CYCLONEDX_IMAGE_NAME:pn-hach-image = "${HACH_PRODUCT_IMAGE_NAME}"
CYCLONEDX_IMAGE_NAME:pn-hach-recovery-image = "${HACH_PRODUCT_IMAGE_NAME}-Recovery"
CYCLONEDX_IMAGE_VERSION = "${HACH_PRODUCT_IMAGE_VERSION}"
CYCLONEDX_IMAGE_VENDOR = "Hach"
CYCLONEDX_IMAGE_ADD_CPE_AND_PURL = "1"
CYCLONEDX_EXPORT_SBOM = "bom.json"

# meta-cyclonedx writes two VEX files: a base one, and a checked one that adds the kernel statements. CI uploads
# vex.json, so give that name to the checked one.
CYCLONEDX_EXPORT_SBOM_CVE_CHECK_VEX = "vex.json"
CYCLONEDX_EXPORT_VEX = "vex-base.json"

# Keep the internal remote out of the image PURL, set the public GitHub url once this layer is published.
CYCLONEDX_IMAGE_PURL_REPOSITORY_URL = ""

# Package entries are enough; the layer list only adds our internal repository URLs.
CYCLONEDX_ADD_LAYER_REFERENCES = "0"

# The layer has classes only, so silence bitbake's "No bb files matched" warning.
BBFILE_PATTERN_IGNORE_EMPTY_cyclonedx = "1"

# These are static or header-only, so they produce no rootfs package and CYCLONEDX_RUNTIME_PACKAGES_ONLY drops them,
# even though their code is linked into the shipped blogic binary. googletest is deliberately absent (test-only).
CYCLONEDX_EXTRA_RUNTIME_RECIPES = "magic_enum sqlitecpp valijson etl"

# Still uncovered: simdjson and json_struct are vendored under hec_fw/*/3rd_party with no recipe, so Yocto cannot see
# them. Closing that needs CYCLONEDX_EXTRA_BOM_FILES from a recipe-generated document.

# Marks kernel CVEs whose affected files were never compiled as not_affected (needs kernel DWARF, cve-debug-info.cfg).
# Uses OE-core's pinned CVE List; CI follows the latest (AUTOREV via yocto_builder.sh). A stale list leaves newer
# kernel CVEs unfiltered.
CYCLONEDX_VEX_ADD_KERNEL_CVE = "1"

# The image's kernel CVE check can rerun alone (e.g. a new CVE List). Make it build the kernel first so the trees
# it reads exist and match the kernel's facts (see the kernel bbappend).
do_cyclonedx_sbom_cve_check[depends] += "virtual/kernel:do_populate_cyclonedx"

# Default "1" splits "A AND B" into separate licence entries, which DependencyTrack may read as alternatives rather
# than combined obligations (DT issue #170). 64 components here are affected. Set to "0" once confirmed against DT.
#CYCLONEDX_SPLIT_LICENSE_EXPRESSIONS = "0"

# CycloneDX is our SBOM of record, so skip Yocto's SPDX.
INHERIT:remove = "create-spdx"
