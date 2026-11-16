# Read-only root filesystem switch. A product turns it on in its distro conf:
# Example: DISTRO_FEATURES:append = " hach-rofs"

# Recipes react through the hach-rofs override, e.g. FOO:append:hach-rofs = "...".
DISTROOVERRIDES .= "${@bb.utils.contains('DISTRO_FEATURES', 'hach-rofs', ':hach-rofs', '', d)}"

# Root filesystem type when hach-rofs is on (U-Boot and kernel need matching support).
HACH_ROFS_FSTYPE ??= "erofs-lz4hc"
