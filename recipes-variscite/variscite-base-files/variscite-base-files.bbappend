# fw_env.config is correct at build time (u-boot-variscite bbappend), so the first-boot fixer is not needed; it also
# fails on a read-only root.
SYSTEMD_SERVICE:${PN}:remove = "var-fw-env-autofix.service"

do_install:append() {
    rm -f ${D}${bindir}/var-fw-env-autofix.sh ${D}${systemd_unitdir}/system/var-fw-env-autofix.service
}
