SUMMARY = "SQLiteC++ - C++ SQLite3 wrapper"
DESCRIPTION = "SQLiteC++ (SQLiteCpp) is a lean and easy to use C++ SQLite3 wrapper."
HOMEPAGE = "https://github.com/HachCompany-Common/SQLiteCpp"
SECTION = "libs"

LICENSE = "MIT"
LIC_FILES_CHKSUM = "file://LICENSE.txt;md5=c57ff486cb0c6befbdf6ba479fd2bdf2"

SRC_URI = "git://github.com/HachCompany-Common/SQLiteCpp.git;protocol=https;branch=master"
SRCREV = "d66a92a53dc4c333e8491584a8ca452dc058c977"

# Last release tag base: https://github.com/HachCompany-Common/SQLiteCpp/releases/tag/3.3.3
# Use the actual version from SHA used above for sqlite3
PV = "3.51.3+git${SRCPV}"

S = "${WORKDIR}/git"

inherit cmake pkgconfig

# No DEPENDS on yocto's sqlite3 recipe - we use internal bundled version, Keep this line here as reference.
#DEPENDS = "sqlite3"

# ----------------------------------------------------------------------------------------------------------------------
# PACKAGECONFIG: only options that current upstream/forked CMakeLists actually exposes and consumes as CMake options.
#   - fts5: Enables Full-Text Search 5 — modern, powerful full-text search with ranking, prefixes, etc.
#   - fts4: Older Full-Text Search (FTS4). Mostly for backward compatibility.
#   - rtree: Enables R*Tree module — spatial indexing (good for GIS, location queries).
#   - threadsafe: Enables full thread safety (serialized mode).
#   - dbstat: Enables dbstat virtual table (useful for analyzing database size and performance).
#   - column-metadata: Enables column metadata APIs (e.g. sqlite3_column_database_name) — useful for ORM & introspection
#   - assert-handler: Enables custom assert handler for better debugging.
#   - omit-load-ext: Omits loadable extension support for better security (we don't need it).
#   - disable-filesystem: Disables C++17 std::filesystem usage (some embedded platforms may not have full support).
#   - stack-protection: Enables stack protection macros for better security against stack overflows.
# ----------------------------------------------------------------------------------------------------------------------
PACKAGECONFIG ??= "column-metadata rtree"

PACKAGECONFIG[column-metadata]    = "-DSQLITE_ENABLE_COLUMN_METADATA=ON,-DSQLITE_ENABLE_COLUMN_METADATA=OFF"
PACKAGECONFIG[assert-handler]     = "-DSQLITE_ENABLE_ASSERT_HANDLER=ON,-DSQLITE_ENABLE_ASSERT_HANDLER=OFF"
PACKAGECONFIG[omit-load-ext]      = "-DSQLITE_OMIT_LOAD_EXTENSION=ON,-DSQLITE_OMIT_LOAD_EXTENSION=OFF"
PACKAGECONFIG[disable-filesystem] = "-DSQLITECPP_DISABLE_STD_FILESYSTEM=ON,-DSQLITECPP_DISABLE_STD_FILESYSTEM=OFF"
PACKAGECONFIG[stack-protection]   = "-DSQLITECPP_USE_STACK_PROTECTION=ON,-DSQLITECPP_USE_STACK_PROTECTION=OFF"
PACKAGECONFIG[rtree]              = "-DSQLITE_ENABLE_RTREE=ON,-DSQLITE_ENABLE_RTREE=OFF"
PACKAGECONFIG[dbstat]             = "-DSQLITE_ENABLE_DBSTAT_VTAB=ON,-DSQLITE_ENABLE_DBSTAT_VTAB=OFF"

# ----------------------------------------------------------------------------------------------------------------------
# Core CMake behavior only.
# Static-only build, internal SQLite enabled.
# ----------------------------------------------------------------------------------------------------------------------
EXTRA_OECMAKE = " \
    -DBUILD_SHARED_LIBS=OFF \
    -DSQLITECPP_INTERNAL_SQLITE=ON \
    -DSQLITECPP_FIND_SQLITE=OFF \
    -DSQLITECPP_INSTALL=ON \
    \
    -DSQLITECPP_BUILD_EXAMPLES=OFF \
    -DSQLITECPP_BUILD_TESTS=OFF \
    -DSQLITECPP_RUN_CPPLINT=OFF \
    -DSQLITECPP_RUN_CPPCHECK=OFF \
    -DSQLITECPP_RUN_DOXYGEN=OFF \
"

# ----------------------------------------------------------------------------------------------------------------------
# Raw SQLite compile-time defines for sqlite3.c
#
# Reference: https://sqlite.org/compile.html#recommended_compile_time_options
#   - SQLITE_DQS: https://sqlite.org/compile.html#dqs
#   - SQLITE_DEFAULT_MEMSTATUS: https://sqlite.org/compile.html#default_memstatus
#   - SQLITE_DEFAULT_WAL_SYNCHRONOUS: https://sqlite.org/compile.html#default_wal_synchronous
#       - https://sqlite.org/pragma.html#pragma_synchronous
#   - SQLITE_THREADSAFE: https://sqlite.org/compile.html#threadsafe
#
# Use CPPFLAGS for -D preprocessor macros. That is cleaner than duplicating them into both CFLAGS and CXXFLAGS.
#
# JSON is intentionally left ON by default (SQLite >= 3.38 has JSON built in). So we DO NOT set SQLITE_OMIT_JSON.
# ----------------------------------------------------------------------------------------------------------------------
SQLITECPP_SQLITE_CPPFLAGS = " \
    -DSQLITE_ENABLE_FTS4 \
    -DSQLITE_ENABLE_FTS5 \
    -DSQLITE_THREADSAFE=1 \
    -DSQLITE_DQS=0 \
    -DSQLITE_DEFAULT_MEMSTATUS=0 \
    -DSQLITE_DEFAULT_WAL_SYNCHRONOUS=1 \
"
CFLAGS:append   = " ${SQLITECPP_SQLITE_CPPFLAGS}"
CPPFLAGS:append = " ${SQLITECPP_SQLITE_CPPFLAGS}"

# Remove the sqlite3.h header installed by sqlitecpp since it would conflict with the one from yocto's libsqlite3-dev.
# Other recipes' will add DEPENDS += "sqlitecpp" along with other packages and they may add indirectly libsqlite3-dev as
# dependency, Hence this will add SYSROOT prepare conflict with this package's .h file vs sqlite3's one.
#
# Since, we're building CPP wrapper with internal bundled sqlite3 with both built as static libs, we do not need to put
# .h file in SDK and yocto's sysroot. So leave yocto's sqlite3 package to provide the .h file for SDK and sysroot so
# that other non hach packages that needs dynamic lib from sqlite3 and C style header then they're are in SYNC with each
# other.
do_install:append() {
    rm -f ${D}${includedir}/sqlite3.h
}

# ----------------------------------------------------------------------------------------------------------------------
# Packaging
# Static-only library: no runtime shared objects.
# Keep ${PN} empty.
# ----------------------------------------------------------------------------------------------------------------------
FILES:${PN} = ""
ALLOW_EMPTY:${PN} = "1"

# Development metadata / headers / CMake package files
#
# ${includedir}/sqlite3.h is intentionally left out since it would conflict with the one from yocto's libsqlite3-dev
# See comments above in do_install for rationale.
#
FILES:${PN}-dev = " \
    ${libdir}/cmake/SQLiteCpp \
    ${includedir}/SQLiteCpp \
    ${datadir}/SQLiteCpp \
"

# Static archives belong in -staticdev
FILES:${PN}-staticdev = " \
    ${libdir}/libSQLiteCpp.a \
    ${libdir}/libsqlite3.a \
"

BBCLASSEXTEND = "native nativesdk"
