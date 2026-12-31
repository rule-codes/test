#if Coverage || Mutation
    internal import Product_Macro
    public import Test

    extension Test.Coverage {
        @Memberwise
        public struct Position: Sendable, Hashable, Comparable {
            public let line: Swift.Int
            public let column: Swift.Int
        }
    }

    extension Test.Coverage.Position {
        public static func < (lhs: Test.Coverage.Position, rhs: Test.Coverage.Position) -> Swift.Bool {
            (lhs.line, lhs.column) < (rhs.line, rhs.column)
        }
    }
#endif
