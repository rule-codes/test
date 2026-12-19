#if Benchmark
    public import Source
    public import Test

    extension Test.Benchmark {
        @frozen public struct Association: Sendable, Hashable {
            public let name: Swift.String
            public let source: Source.Location

            public init(name: consuming Swift.String, source: Source.Location) {
                self.name = name
                self.source = source
            }
        }
    }
#endif
