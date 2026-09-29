FILESEXTRAPATHS:prepend := "${THISDIR}/${PN}:"

# Force open-source edition
QT_EDITION = "opensource"

# meta-freescale sets PACKAGECONFIG_GRAPHICS:imxpxp = "gles2" unconditionally, without checking for the 'opengl' 
# DISTRO_FEATURE. gles2 DEPENDS on virtual/egl, and hec.inc removes opengl/opencl/vulkan, which makes mesa itself 
# unbuildable (mesa.inc ANY_OF_DISTRO_FEATURES = "opencl opengl vulkan") - so nothing can provide virtual/egl and qtbase
# becomes unbuildable. The i.MX6ULL has no GPU & we render via linuxfb, so drop gles2 and keep what the non-imx default
# would have computed.
#
# Must use the :imxpxp override (a plain assignment loses to it); this layer parses after meta-freescale.
PACKAGECONFIG_GRAPHICS:imxpxp = "no-opengl linuxfb"

# Remove everything we don't need
# PACKAGECONFIG:remove = "\
#     accessibility dbus glib opengl gles2 eglfs wayland xcb vulkan \
#     kms gbm tests examples directfb gtk cups sql-mysql sql-odbc sql-psql \
#     journald lttng ctf brotli gssapi libproxy mtdev \
# "

# Keep only essentials for linuxfb + Widgets + basic input/fonts
# PACKAGECONFIG:append = " \
#     linuxfb widgets gui fontconfig freetype harfbuzz jpeg png \
#     udev libinput tslib icu zlib zstd \
# "

# Explicitly set linuxfb as default platform
#QT_QPA_DEFAULT_PLATFORM = "linuxfb"
