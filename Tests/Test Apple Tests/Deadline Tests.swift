#if Text
    import Dispatch
    internal import Test
    import Testing

    @testable import Test_Apple

    func stall() {
        _ = DispatchSemaphore(value: 0).wait(timeout: .now() + .seconds(20))
    }

    #if os(macOS) || os(Linux) || os(Windows)
        extension Relation.Test {
            @Suite struct Deadline {
                @Test(.timeLimit(.minutes(1))) func `work that outlasts its deadline stops the process, although its thread is blocked`() async {
                    await #expect(processExitsWith: .failure) {
                        await NeutralTest.Apple.Deadline.limited("the stalled work", to: .milliseconds(200)) {
                            stall()
                        }
                    }
                }

                @Test(.timeLimit(.minutes(1))) func `work that ends within its deadline leaves the process running, also once the deadline has passed`() async {
                    await #expect(processExitsWith: .success) {
                        await NeutralTest.Apple.Deadline.limited("the quick work", to: .milliseconds(200)) {}
                        try await Task.sleep(for: .milliseconds(600))
                    }
                }

                @Test(.timeLimit(.minutes(1))) func `work that throws within its deadline throws what it threw, and the deadline is off`() async {
                    await #expect(processExitsWith: .success) {
                        struct Stop: Swift.Error {}
                        do {
                            try await NeutralTest.Apple.Deadline.limited("the failing work", to: .milliseconds(200)) { throw Stop() }
                            fatalError("the work's error was swallowed")
                        } catch is Stop {
                            try await Task.sleep(for: .milliseconds(600))
                        }
                    }
                }

                @Test(.deadline(.seconds(60))) func `a test under a deadline it keeps passes`() {
                    #expect(Bool(true))
                }
            }
        }
    #endif
#endif
