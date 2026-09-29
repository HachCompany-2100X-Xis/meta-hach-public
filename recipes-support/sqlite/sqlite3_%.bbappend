# Enable readline support in sqlite - this is needed for better terminal support (eg. keyboard arrow keys)
PACKAGECONFIG:append = " readline"
PACKAGECONFIG:class-native:append = " readline"

# oe-core's sqlite3.inc passes `--with-readline-header=${includedir}/...`, which is the on-target `/usr/include`, so
# so configure emits `-I/usr/include` and gcc-cross fails with `-Werror=poison-system-directories`. STAGING_INCDIR
# is the same path inside the recipe sysroot. Drop this once oe-core fixes the varflag upstream.
PACKAGECONFIG[readline] = "--enable-readline --with-readline-header=${STAGING_INCDIR}/readline/readline.h,--disable-readline,readline ncurses"

