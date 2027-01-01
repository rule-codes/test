#if Coverage || Mutation
    internal import Path
    public import Test

    extension Test.Coverage {
        public enum Exception: Sendable, Hashable {
            case endless
            case headerStatic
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
            case .headerStatic: "static function of a C header, which Swift compiles without a counter"
            case .operand: "closure the compiler makes for the right-hand side of ||, && or ??"
            case .unboundedSlice: "closure the compiler makes for ... in an unbounded slice, which takes a type with no values"
            case .returnsNever: "returns Never, or is written inside what does"
            case .takesNever: "has a Never parameter, or is written inside what does"
            case .trapMessage: "message of a trap"
            }
        }
    }

    extension Test.Coverage.Exception {
        public init?(header function: Test.Coverage.Function) {
            let file = function.file.description
            guard function.count == 0,
                [".h", ".hh", ".hpp", ".hxx"].contains(where: file.hasSuffix),
                function.mangled.contains(where: { $0 == ":" || $0 == ";" }),
                !["$s", "-[", "+["].contains(where: function.mangled.hasPrefix)
            else { return nil }
            self = .headerStatic
        }
    }
#endif
