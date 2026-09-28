# Variscite's bbappend (meta-variscite-sdk-imx/dynamic-layers/qt6-layer/) appends qtbase-examples to this packagegroup.
RDEPENDS:${PN}:remove = " \
    qtbase-examples \
"

# wrynose's packagegroup-qt6-imx.bb newly adds:
#     QT6_IMAGE_INSTALL_PYTHON_MODULES = "python3-pyside6 python3-shiboken6"
#
# Neither recipe exists in this tree, so this would be an unsatisfiable RDEPENDS, except NXP already defuses it in 
# meta-imx/meta-imx-sdk/conf/layer.conf:
#     RDEPENDS:${PN}:remove:pn-packagegroup-qt6-imx = "python3-pyside6 python3-shiboken6"
#     BBMASK += ".../pyside6/python3-{pyside6,shiboken6}_git.bbappend"
#
# Re-enable the block below if a future meta-imx drops that workaround.
#RDEPENDS:${PN}:remove = " \
#    python3-pyside6 \
#    python3-shiboken6 \
#"
