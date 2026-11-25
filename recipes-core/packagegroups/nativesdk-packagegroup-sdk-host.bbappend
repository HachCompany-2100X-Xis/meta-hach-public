# meta-freescale adds mxsldr, the i.MX23/i.MX28 USB loader: not used for i.MX6/8, and its upstream (source.denx.de)
# is unreliable, which broke SDK builds without a download cache.
RDEPENDS:${PN}:remove = "nativesdk-mxsldr"
