// Compiled with the SDK by ci/test-sdk.sh into a shared library that links
// the static Swift runtime, like a C or C++ library with some Swift inside.
// It uses C++ interoperability (CxxStdlib), as such libraries tend to, and
// calls into a static archive of its own (extra.c).
import CxxStdlib

@_silgen_name("extra_answer")
func extraAnswer() -> Int32

@_cdecl("greet_answer")
public func greetAnswer() -> Int32 {
    let answer = std.string("42")
    return (Int32(String(answer)) ?? 0) == extraAnswer() ? 42 : 0
}
