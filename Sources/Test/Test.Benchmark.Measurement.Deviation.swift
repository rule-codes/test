public import Sample

extension Test.Benchmark.Measurement {

    /// How far the durations of a measurement spread from its center.
    public struct Deviation: Sendable {

        @usableFromInline
        let batch: Sample.Batch<Duration>

        @usableFromInline
        init(batch: Sample.Batch<Duration>) {
            self.batch = batch
        }
    }
}

extension Test.Benchmark.Measurement.Deviation {

    /// The sample standard deviation, or `.zero` for fewer than two durations.
    public var standard: Duration {
        batch.standardDeviation(using: .duration) ?? .zero
    }

    /// The median absolute deviation from the median, or `nil` for no durations.
    public var medianAbsolute: Duration? {
        batch.medianAbsoluteDeviation
    }
}
