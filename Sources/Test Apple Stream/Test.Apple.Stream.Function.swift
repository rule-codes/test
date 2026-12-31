#if Stream
    internal import Product_Macro
    public import Test

    extension Test.Apple.Stream {
        @Memberwise
        public struct Function: Hashable, Sendable {
            public let id: Swift.String
            public let name: Swift.String
            public let place: Place?
        }
    }

    extension Test.Apple.Stream.Function {
        public var filter: Swift.String {
            "^" + id.map { #"\^$.|?*+()[]{}/"#.contains($0) ? "\\\($0)" : "\($0)" }.joined() + "$"
        }
    }
#endif
