# Read-only root filesystem switch. A product turns it on in its distro conf:
# Example: DISTRO_FEATURES:append = " hach-rofs"

# Recipes react through the hach-rofs override, e.g. FOO:append:hach-rofs = "...".
DISTROOVERRIDES .= "${@bb.utils.contains('DISTRO_FEATURES', 'hach-rofs', ':hach-rofs', '', d)}"

# Root filesystem type when hach-rofs is on (U-Boot and kernel need matching support).
HACH_ROFS_FSTYPE ??= "erofs-lz4hc"

# Only hach-image: hach-recovery-image requires hach-image.bb but stays a normal read-write installer system.
IMAGE_FEATURES:append:pn-hach-image:hach-rofs = " read-only-rootfs"

# The raw image for installer and WIC; a zstd copy for the .swu (smaller download, same image in the bank).
IMAGE_FSTYPES:append:pn-hach-image:hach-rofs = " ${HACH_ROFS_FSTYPE} ${HACH_ROFS_FSTYPE}.zst"

# WIC of hach-image: the read-only layout (EROFS rootfs1, raw rootfs2). The recovery WIC keeps the original.
WKS_FILE:pn-hach-image:hach-rofs = "hach-imx-uboot-spl-bootpart-rofs.wks.in"
WKS_FILE_DEPENDS:append:pn-hach-image:hach-rofs = " erofs-utils-native"
