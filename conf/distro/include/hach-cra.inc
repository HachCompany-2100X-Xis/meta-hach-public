# CRA access control switch. A product turns it on in its distro conf:
# Example: DISTRO_FEATURES:append = " hach-cra"
#
# On: hach-access is installed and a signed token is the only way in (SSH, serial console, ZMQ CURVE); no shared SSH
# keys and no root password in the image.
# Off: development access as before, shared SSH keys and the root password, nothing from hach-access.

# Recipes react through the hach-cra override, e.g. FOO:append:hach-cra = "...".
DISTROOVERRIDES .= "${@bb.utils.contains('DISTRO_FEATURES', 'hach-cra', ':hach-cra', '', d)}"
