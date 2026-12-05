public import Cardinal
public import Sample

extension Test.Benchmark {

    public struct Measurement: Sendable {

        public let durations: [Swift.Duration]

        public let batch: Sample.Batch<Swift.Duration>

        public init(durations: [Swift.Duration]) {
            self.durations = durations
            self.batch = Sample.Batch(durations)
        }
    }
}

extension Test.Benchmark.Measurement {

    public var min: Swift.Duration {
        batch.min ?? .zero
    }

    public var max: Swift.Duration {
        batch.max ?? .zero
    }

    public var median: Swift.Duration {
        batch.median ?? .zero
    }

    public var mean: Swift.Duration {
        batch.mean(using: .duration) ?? .zero
    }

    public var p50: Swift.Duration {
        batch.p50 ?? .zero
    }

    public var p75: Swift.Duration {
        batch.p75 ?? .zero
    }

    public var p90: Swift.Duration {
        batch.p90 ?? .zero
    }

    public var p95: Swift.Duration {
        batch.p95 ?? .zero
    }

    public var p99: Swift.Duration {
        batch.p99 ?? .zero
    }

    public var p999: Swift.Duration {
        batch.p999 ?? .zero
    }

    public func percentile(_ p: Double) -> Swift.Duration {
        batch.percentile(p) ?? .zero
    }

    public var deviation: Deviation {
        Deviation(batch: batch)
    }

    public var coefficientOfVariation: Double? {
        batch.coefficientOfVariation(using: .duration)
    }

    /// The number of durations more than `k` median absolute deviations from the median, or `nil`
    /// when the measurement has no spread to measure that by.
    public func outliers(threshold k: Double = 3.0) -> Cardinal? {
        batch.outlierCount(threshold: k).map { Cardinal(UInt($0)) }
    }
}

extension Test.Benchmark.Measurement {

    @available(*, deprecated, renamed: "deviation.standard")
    public var standardDeviation: Swift.Duration {
        deviation.standard
    }

    @available(*, deprecated, renamed: "deviation.medianAbsolute")
    public var medianAbsoluteDeviation: Swift.Duration? {
        deviation.medianAbsolute
    }

    @available(*, deprecated, message: "use outliers(threshold:), which counts in Cardinal")
    public func outlierCount(threshold k: Double = 3.0) -> Int? {
        batch.outlierCount(threshold: k)
    }
}

#if !hasFeature(Embedded)
    extension Test.Benchmark.Measurement: Codable {
        private enum CodingKeys: Swift::String, CodingKey {
            case durations
        }

        public func encode(to encoder: any Encoder) throws {
            var container = encoder.container(keyedBy: CodingKeys.self)
            try container.encode(durations, forKey: .durations)
        }

        public init(from decoder: any Decoder) throws {
            let container = try decoder.container(keyedBy: CodingKeys.self)
            let durations = try container.decode([Swift.Duration].self, forKey: .durations)
            self.durations = durations
            self.batch = Sample.Batch(durations)
        }
    }
#endif

extension Test.Benchmark.Measurement: Comparable {

    public static func < (
        lhs: Test.Benchmark.Measurement,
        rhs: Test.Benchmark.Measurement
    ) -> Bool {
        lhs.median < rhs.median
    }

    public static func == (
        lhs: Test.Benchmark.Measurement,
        rhs: Test.Benchmark.Measurement
    ) -> Bool {
        lhs.median == rhs.median
    }
}

extension Sample.Metric {

    @inlinable
    public func extract(from measurement: Test.Benchmark.Measurement) -> Swift.Duration {
        self.extract(from: measurement.batch, using: .duration) ?? .zero
    }
}
