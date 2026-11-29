SUMMARY = "Grand Central Dispatch (libdispatch), static C library"
DESCRIPTION = "libdispatch and BlocksRuntime as position independent static \
archives, in the static resource directory of Swift, for programs and \
libraries that link the Swift runtime with -static-stdlib."
HOMEPAGE = "https://github.com/swiftlang/swift-corelibs-libdispatch"
LICENSE = "Apache-2.0"
LIC_FILES_CHKSUM = "file://LICENSE;md5=1cd73afe3fb82e8d5c899b9d926451d0"

require swift-version.inc

PV = "${SWIFT_VERSION}"

FILESEXTRAPATHS:prepend := "${THISDIR}/libdispatch:"

SRC_URI = "\
    ${SRC_URI_SWIFT_LIBDISPATCH} \
    file://0001-benchmark-Make-the-integer-to-floating-point-convers.patch \
"
S = "${SWIFT_LIBDISPATCH_SRCDIR}"

inherit cmake swift-triple

# Position independent code, so that a shared library can link the archives,
# like the static Swift runtime.
EXTRA_OECMAKE = "\
    -DCMAKE_BUILD_TYPE=Release \
    -DENABLE_SWIFT=OFF \
    -DBUILD_TESTING=OFF \
    -DBUILD_SHARED_LIBS=OFF \
    -DCMAKE_POSITION_INDEPENDENT_CODE=ON \
"
require libdispatch-common.inc

# The static link arguments of the Swift runtime (static-stdlib-args.lnk) name
# -ldispatch -lBlocksRuntime, and swiftc searches its static resource
# directory first. The headers and manual pages come with libdispatch.
do_install:append() {
    install -d ${D}${libdir}/swift_static/${SWIFT_PLATFORM}
    mv ${D}${libdir}/libdispatch.a ${D}${libdir}/libBlocksRuntime.a ${D}${libdir}/swift_static/${SWIFT_PLATFORM}/
    rm -rf ${D}${includedir} ${D}${datadir}
}

FILES:${PN}-staticdev = "${libdir}/swift_static"
# Only the archives are packaged: the headers are in libdispatch-dev.
RDEPENDS:${PN}-staticdev = "libdispatch-dev"
