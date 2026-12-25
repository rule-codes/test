#if Text
    internal import Dispatch
    public import Test
    public import Testing

    extension Test::Test.Apple {
        @frozen public struct Deadline: Testing.SuiteTrait, Testing.TestTrait {
            public let limit: Swift.Duration

            public init(limit: Swift.Duration) {
                self.limit = limit
            }
        }
    }

    extension Test::Test.Apple.Deadline {
        @concurrent
        static func limited<Failure: Swift.Error>(
            _ name: Swift.String,
            to limit: Swift.Duration,
            _ body: @Sendable @concurrent () async throws(Failure) -> Void
        ) async throws(Failure) {
            let (seconds, attoseconds) = limit.components
            let nanoseconds = Int(clamping: seconds) &* 1_000_000_000 &+ Int(attoseconds / 1_000_000_000)
            let timer = DispatchSource.makeTimerSource(queue: .global())
            timer.setEventHandler {
                // swift-linter:disable:next fatal error outside tests
                // REASON: stopping the process is what a deadline is for: a blocked thread ignores cancellation, and only a trap ends the run and names the test.
                fatalError("\(name) did not end within \(limit): the process is stopped here, so the run fails and reports what had started")
            }
            timer.schedule(deadline: .now() + .nanoseconds(nanoseconds))
            timer.resume()
            defer { timer.cancel() }
            try await body()
        }
    }

    extension Test::Test.Apple.Deadline: Testing.TestScoping {
        @concurrent
        public func provideScope(
            for test: Testing.Test,
            testCase: Testing.Test.Case?,
            performing function: @Sendable @concurrent () async throws -> Void
        ) async throws {
            try await Self.limited(test.name, to: limit, function)
        }
    }

    extension Testing.Trait where Self == Test::Test.Apple.Deadline {
        public static func deadline(_ limit: Swift.Duration) -> Self {
            Test::Test.Apple.Deadline(limit: limit)
        }
    }

    extension Test::Test.Apple.Deadline: Swift.Equatable {}
    extension Test::Test.Apple.Deadline: Swift.Hashable {}
#endif
