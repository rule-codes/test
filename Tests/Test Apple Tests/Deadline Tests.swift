#if Text
    import Dispatch
    import Foundation
    internal import Test
    import Standard_Library_Extensions_Test_Support
    import Testing

    @testable import Test_Apple

    func stall() {
        _ = DispatchSemaphore(value: 0).wait(timeout: .now() + .seconds(20))
    }

    func keepCoverageThroughTrap() {
        for trap in [SIGILL, SIGABRT] { signal(trap) { _ in exit(EXIT_FAILURE) } }
        #if !os(Windows)
            signal(SIGTRAP) { _ in exit(EXIT_FAILURE) }
        #endif
    }

    #if os(macOS) || os(Linux) || os(Windows)
        extension Relation.Test {
            @Suite struct Deadline {
                @Test(.hang) func `work that outlasts its deadline stops the process, although its thread is blocked`() async {
                    await #expect(processExitsWith: .failure) {
                        keepCoverageThroughTrap()
                        await NeutralTest.Apple.Deadline.limited("the stalled work", to: .milliseconds(200)) {
                            stall()
                        }
                    }
                }

                @Test(.hang, .bug("https://github.com/rule-codes/Issues/issues/440")) func `work that ends within its deadline leaves the process running, also once the deadline has passed`() async {
                    await #expect(processExitsWith: .success) {
                        await NeutralTest.Apple.Deadline.limited("the quick work", to: .milliseconds(200)) {}
                        try await Task.sleep(for: .milliseconds(600))
                    }
                }

                @Test(.hang, .bug("https://github.com/rule-codes/Issues/issues/440")) func `work that throws within its deadline throws what it threw, and the deadline is off`() async {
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

                @Test(
                    arguments: [
                        (Duration.zero, 1_000), (.seconds(-1), 1_000), (Duration(attoseconds: .min), 1_000), (.nanoseconds(1), 1_001),
                        (.milliseconds(1_500), 1_500_001_000), (.seconds(20_000_000), 20_000_000_000_001_000),
                        (Duration(attoseconds: Int128(UInt64.max - 1_000) * 1_000_000_000), .max),
                        (Duration(attoseconds: Int128(UInt64.max - 999) * 1_000_000_000), .max),
                        (Duration(attoseconds: Int128(UInt64.max) * 1_000_000_000 + 1_000_000_000), .max), (Duration(attoseconds: .max), .max),
                    ] as [(Duration, UInt64)]
                ) func `a deadline ends its limit after the start, at once without time and never past the end of the clock`(
                    limit: Duration,
                    end: UInt64
                ) {
                    let start = DispatchTime(uptimeNanoseconds: 1_000)
                    #expect(NeutralTest.Apple.Deadline.moment(limit, after: start).uptimeNanoseconds == end)
                }

                @Test(.hang) func `a deadline runs the test it is given`() async throws {
                    try await confirmation { ran in
                        try await NeutralTest.Apple.Deadline(limit: .seconds(60)).provideScope(
                            for: try #require(Testing.Test.current),
                            testCase: nil
                        ) { ran() }
                    }
                }

                @Test(.deadline(.seconds(60))) func `a test under a deadline it keeps passes`() {
                    #expect(Bool(true))
                }
            }
        }
    #endif
#endif
