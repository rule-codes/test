#if Property
    public import Arbitrary
    public import Cardinal

    extension Test.Property {
        @frozen public enum Failure<Value: Sendable, Reason: Swift.Error>: Swift.Error {
            case falsified(Counterexample<Value, Reason>)

            case undrawable(Arbitrary<Value>.Error, seed: UInt64, run: Cardinal)
        }
    }

    extension Test.Property.Failure: CustomStringConvertible {
        public var description: String {
            switch self {
            case .falsified(let counterexample):
                counterexample.description

            case .undrawable(let error, let seed, let run):
                "no value \(run) could be drawn from seed \(seed): \(error); replay with Test.Property(seed: \(seed))"
            }
        }
    }

    extension Test.Property.Failure: Swift.Equatable where Value: Swift.Equatable, Reason: Swift.Equatable {}
    extension Test.Property.Failure: Swift.Hashable where Value: Swift.Hashable, Reason: Swift.Hashable {}
#endif
