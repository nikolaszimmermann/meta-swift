#!/bin/bash
# Install the SDK that the CI build produced and compile a Swift program with
# it, to check that the SDK works and not only that it builds. Runs in the kas
# container, where the build directory is /build and this layer is /repo:
#
#   kas-container shell ci/kas/<config>.yml -c /repo/ci/test-sdk.sh

set -e

layer=$(cd "$(dirname "$0")/.." && pwd)
build=${BUILDDIR:-/build}

# The build directory persists across CI runs: take the newest installer.
installer=$(ls -t "$build"/tmp/deploy/sdk/*-toolchain-*.sh | head -n 1)
sdk=$build/sdk-test
rm -rf "$sdk"
# The installed SDK takes several GB and is only needed here.
trap 'rm -rf "$sdk"' EXIT
sh "$installer" -y -d "$sdk"

# The environment scripts reference unset variables, so no set -u.
for env in "$sdk"/environment-setup-*; do
    . "$env"
done

# The programs stay in the build directory, outside the SDK: the swift_sdk
# runtime test runs hello in QEMU (SWIFT_SDK_TEST_PROGRAM in
# ci/kas/common.yml).
programs=$build/sdk-test-programs
rm -rf "$programs"
mkdir -p "$programs"
program=$programs/hello
# SWIFTFLAGS holds several flags, split on purpose.
# shellcheck disable=SC2086
"$SWIFTC" -target "$SWIFT_TARGET" $SWIFTFLAGS -O \
    -o "$program" "$layer/ci/sdk-test/hello.swift"
$READELF -h "$program" | grep -E 'Class|Machine'

# The C/C++ compiler for code that Swift imports: the private clang of the SDK.
# SWIFT_CLANGCXX holds several words, split on purpose.
# shellcheck disable=SC2086
$SWIFT_CLANGCXX -O2 -o "$programs/hello-cxx" "$layer/ci/sdk-test/hello.cpp"
$READELF -h "$programs/hello-cxx" | grep -E 'Machine'
$READELF -p .comment "$programs/hello-cxx" | grep -q 'clang version' ||
    { echo "hello-cxx was not compiled by clang" >&2; exit 1; }
# CMake compiles assembly with the first word of the compiler variable only.
# The clang link named after the target has to compile for the target alone.
asm_cc=${SWIFT_CLANGCC%% *}
printf '.text\n' | "$asm_cc" --sysroot="$SDKTARGETSYSROOT" -c -x assembler \
    -o "$programs/empty.o" -
machine=$($READELF -h "$program" | grep 'Machine')
[ "$($READELF -h "$programs/empty.o" | grep 'Machine')" = "$machine" ] ||
    { echo "$asm_cc does not assemble for the target:$machine" >&2; exit 1; }

# The static runtime, when the SDK carries it (SWIFT_STATIC_STDLIB).
if [ -n "${SWIFT_STATIC_STDLIB_FLAGS:-}" ]; then
    # SWIFTFLAGS and SWIFT_STATIC_STDLIB_FLAGS hold several flags.
    # shellcheck disable=SC2086
    "$SWIFTC" -target "$SWIFT_TARGET" $SWIFTFLAGS $SWIFT_STATIC_STDLIB_FLAGS -O -parse-as-library \
        -o "$programs/hello-static" "$layer/ci/sdk-test/hello-static.swift"
    # The library also links a static archive of its own, whose symbols it
    # must keep exporting: only those of the runtime stay hidden.
    # shellcheck disable=SC2086
    $SWIFT_CLANGCC -fPIC -O2 -c -o "$programs/extra.o" "$layer/ci/sdk-test/extra.c"
    $AR rcs "$programs/libextra.a" "$programs/extra.o"
    # shellcheck disable=SC2086
    "$SWIFTC" -target "$SWIFT_TARGET" $SWIFTFLAGS $SWIFT_STATIC_STDLIB_FLAGS -O -emit-library \
        -cxx-interoperability-mode=default -module-name Greet -o "$programs/libgreet.so" "$layer/ci/sdk-test/greet.swift" \
        "$programs/libextra.a"
    for f in "$programs/hello-static" "$programs/libgreet.so"; do
        if $READELF -d "$f" | grep NEEDED | grep -E 'swift|dispatch|BlocksRuntime'; then
            echo "${f##*/} still needs the shared Swift runtime" >&2
            exit 1
        fi
    done
    # The library exports its own symbols, not those of the runtime: the C
    # entry points (swift_retain, ...) and the Swift symbols of the standard
    # library, whose mangled names start with $ss.
    for symbol in greet_answer extra_answer; do
        $NM -D --defined-only "$programs/libgreet.so" | grep -q " $symbol\$" ||
            { echo "libgreet.so does not export $symbol" >&2; exit 1; }
    done
    if $NM -D --defined-only "$programs/libgreet.so" | grep -E ' (swift_|\$ss)'; then
        echo "libgreet.so exports the symbols of the Swift runtime" >&2
        exit 1
    fi
    echo "Static runtime test passed"
else
    echo "The SDK has no static Swift runtime: skipping its test"
fi
echo "SDK test passed: $SWIFT_TARGET"
