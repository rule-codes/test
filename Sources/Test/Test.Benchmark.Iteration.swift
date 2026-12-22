public import Cardinal

extension Test.Benchmark {

    @frozen public struct Iteration: Hashable {

        public var count: Int

        public var warmup: Int

        public init(
            count: Cardinal = 10,
            warmup: Cardinal = 0
        ) {
            self.count = Int(clamping: count)
            self.warmup = Int(clamping: warmup)
        }
    }
}

#if !hasFeature(Embedded)
    extension Test.Benchmark.Iteration: Codable {}
#endif
