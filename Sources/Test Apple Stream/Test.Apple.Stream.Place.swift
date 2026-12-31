#if Stream
    internal import Product_Macro
    public import Test

    extension Test.Apple.Stream {
        @Memberwise
        public struct Place: Hashable, Sendable {
            public let source: Swift.String
            public let line: Swift.Int
        }
    }

    extension Test.Apple.Stream.Place: CustomStringConvertible {
        public var description: Swift.String { "\(source):\(line)" }
    }
#endif
