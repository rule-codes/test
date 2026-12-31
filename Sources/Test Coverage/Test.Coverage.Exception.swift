#if Coverage || Mutation
    public import Test

    extension Test.Coverage {
        public enum Exception: Sendable, Hashable {
            case endless
            case operand
            case returnsNever
            case takesNever
            case trapMessage
            case unboundedSlice
        }
    }

    extension Test.Coverage.Exception {
        public var spelled: Swift.String {
            switch self {
            case .endless: "after a loop that never ends"
            case .operand: "closure the compiler makes for the right-hand side of ||, && or ??"
            case .unboundedSlice: "closure the compiler makes for ... in an unbounded slice, which takes a type with no values"
            case .returnsNever: "returns Never, or is written inside what does"
            case .takesNever: "has a Never parameter, or is written inside what does"
            case .trapMessage: "message of a trap"
            }
        }
    }
#endif
