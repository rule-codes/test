#if Mutation
    public import Test

    extension Test.Mutation {
        public enum Kind: Swift.Int, Sendable, Hashable, Comparable {
            case comparison
            case condition
            case result
            case call
            case body
        }
    }

    extension Test.Mutation.Kind {
        public static func < (lhs: Test.Mutation.Kind, rhs: Test.Mutation.Kind) -> Swift.Bool { lhs.rawValue < rhs.rawValue }

        public var spelled: Swift.String {
            switch self {
            case .comparison: "comparison"
            case .condition: "condition"
            case .result: "result"
            case .call: "call"
            case .body: "body"
            }
        }
    }
#endif
