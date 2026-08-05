# Backport the pseudo openat2 fix without moving poky.
#
# Host GNU tar 1.35 traverses directories with the openat2() syscall. The pseudo shipped
# with our poky baseline (1.9.0+git, SRCREV 0d292df6) does not wrap openat2, so it loses
# track of the directory fd and every subsequent *at() call fails ("got *at() syscall for
# unknown directory, fd N" / EFAULT / "Bad address"). This breaks do_package's tar-based
# image->package copy (first seen on the ui recipe, but it hits any fresh do_package).
#
# The fix is entirely in pseudo's own source: poky scarthgap-5.0.16 bumped pseudo to
# 1.9.3+git (SRCREV 9ab5135), which adds the openat2 wrapper + EFAULT return handling
# (upstream commits be14bb7 "openat2: Add dummy wrapper", 472c897 "Avoid openat2 usage via
# syscall", 899736e "Ensure SYS_openat2 is defined", 9ce8c09/125b020 EFAULT fixes).
#
# We pull just that pseudo revision here rather than bumping poky itself, because poky
# 5.0.16 also bumps versions (sudo 1.9.15p5->1.9.17p1, cryptodev-linux 1.13->1.14, ...)
# that break the version-pinned .bbappends in the locked NXP/variscite BSP (meta-imx),
# which cannot be realigned without a whole new BSP release.
#
# Remove this bbappend once poky is updated to >= scarthgap-5.0.16.

# Prefer this layer's copy of older-glibc-symbols.patch (the 5.0.16 version, updated for
# the 1.9.3 Makefile.in) over poky's baseline copy, which only applies to 1.9.0.
FILESEXTRAPATHS:prepend := "${THISDIR}/files:"

SRCREV = "9ab513512d8b5180a430ae4fa738cb531154cdef"
PV = "1.9.3+git"

# These two patches were upstreamed into pseudo by 1.9.3 and would fail to re-apply.
SRC_URI:remove = "file://0001-configure-Prune-PIE-flags.patch file://glibc238.patch"

# From 5.0.16 pseudo.inc: keep fakeroot setscene tasks from running before pseudo-native
# and its runtime deps are in the sysroot (also clears the do_package_setscene useradd
# warning seen during rebuilds).
PSEUDO_SETSCENE_DEPS = ""
PSEUDO_SETSCENE_DEPS:class-native = "sqlite3-native:do_populate_sysroot"
do_populate_sysroot_setscene[depends] += "${PSEUDO_SETSCENE_DEPS}"
