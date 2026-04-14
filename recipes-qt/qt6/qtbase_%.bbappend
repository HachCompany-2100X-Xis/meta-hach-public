FILESEXTRAPATHS:prepend := "${THISDIR}/${PN}:"

# Pure open-source, no commercial modules, no heavy graphics/QML

# Force open-source edition
QT_EDITION = "opensource"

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

PACKAGECONFIG:remove = " examples tests"
