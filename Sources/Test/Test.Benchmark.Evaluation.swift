import Product_Macro
public import Sample

extension Test.Benchmark {

    @Memberwise
    @frozen public struct Evaluation: Hashable {

        public var threshold: Swift.Duration?

        public var metric: Metric = Metric.median

        public var baselineTolerance: Double?

        public var trackAllocations: Bool = false

        public var printResults: Bool = true
    }
}

#if !hasFeature(Embedded)
    extension Test.Benchmark.Evaluation: Codable {}
#endif
