#if Property
    public import Cardinal

    extension Test.Property {
        @frozen public struct Counterexample<Value: Sendable, Reason: Swift.Error> {
            public let seed: UInt64

            public let run: Cardinal

            public let value: Value

            public let smallest: Value

            public let reason: Reason

            public init(seed: UInt64, run: Cardinal, value: Value, smallest: Value, reason: Reason) {
                self.seed = seed
                self.run = run
                self.value = value
                self.smallest = smallest
                self.reason = reason
            }
        }
    }

    extension Test.Property.Counterexample: CustomStringConvertible {
        public var description: String {
            """
            falsified by value \(run) of seed \(seed); replay with Test.Property(seed: \(seed))
            value: \(String(reflecting: value))
            smallest: \(String(reflecting: smallest))
            reason: \(reason)
            """
        }
    }

    extension Test.Property.Counterexample: Swift.Equatable where Value: Swift.Equatable, Reason: Swift.Equatable {}
    extension Test.Property.Counterexample: Swift.Hashable where Value: Swift.Hashable, Reason: Swift.Hashable {}
#endif
