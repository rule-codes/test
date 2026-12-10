public import Sample
extension Test.Benchmark {

    @frozen public struct Evaluation: Sendable, Hashable {

        public var threshold: Swift.Duration?

        public var metric: Metric

        public var baselineTolerance: Double?

        public var trackAllocations: Bool

        public var printResults: Bool

        public init(
            threshold: Swift.Duration? = nil,
            metric: Metric = .median,
            baselineTolerance: Double? = nil,
            trackAllocations: Bool = false,
            printResults: Bool = true
        ) {
            self.threshold = threshold
            self.metric = metric
            self.baselineTolerance = baselineTolerance
            self.trackAllocations = trackAllocations
            self.printResults = printResults
        }
    }
}

#if !hasFeature(Embedded)
    extension Test.Benchmark.Evaluation: Codable {}
#endif
