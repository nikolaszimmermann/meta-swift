// Compiled with the SDK by ci/test-sdk.sh, against the static Swift runtime
// (swiftc -static-stdlib): an async main and a task group need Concurrency
// and libdispatch, so the program links all of the static runtime. The
// swift_sdk runtime test runs it in QEMU and checks the output.
@main
struct HelloStatic {
    static func main() async {
        let sum = await withTaskGroup(of: Int.self) { group in
            for i in 1...4 {
                group.addTask { i * i }
            }
            return await group.reduce(0, +)
        }
        print("Hello from the static Swift runtime, \(sum)")
    }
}
