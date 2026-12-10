public import Cardinal

extension Test.Benchmark {

    @frozen public struct Iteration: Sendable, Hashable {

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

extension Test.Benchmark.Iteration {

    @_disfavoredOverload
    @available(*, deprecated, message: "init(count:warmup:) takes Cardinal counts: init(count: Cardinal(UInt(n)), warmup: Cardinal(UInt(m)))")
    public init<Integer: BinaryInteger>(count: Integer, warmup: Integer = 0) {
        self.count = Int(count)
        self.warmup = Int(warmup)
    }
}

#if !hasFeature(Embedded)
    extension Test.Benchmark.Iteration: Codable {}
#endif
