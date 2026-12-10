public import Sample

extension Test.Benchmark.Measurement {

    @frozen public struct Deviation: Sendable {

        @usableFromInline
        let batch: Sample.Batch<Swift.Duration>

        @usableFromInline
        init(batch: Sample.Batch<Swift.Duration>) {
            self.batch = batch
        }
    }
}

extension Test.Benchmark.Measurement.Deviation {

    public var standard: Swift.Duration {
        batch.deviation(.standard, using: .duration) ?? .zero
    }

    public var medianAbsolute: Swift.Duration? {
        batch.deviation(.medianAbsolute)
    }
}
