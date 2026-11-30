RDEPENDS:${PN}:append:swiftllvm = "${@bb.utils.contains('SWIFTSDK', '1', ' swift-stdlib-dev libdispatch-dev swift-dispatch-dev swift-foundation-dev', '', d)}"
# The static runtime, see SWIFT_STATIC_STDLIB.
RDEPENDS:${PN}:append:swiftllvm:libc-glibc = " ${@'swift-stdlib-staticdev libdispatch-static-staticdev' if d.getVar('SWIFTSDK') == '1' and d.getVar('SWIFT_STATIC_STDLIB') == '1' else ''}"
