import Sample

extension Test.Benchmark {

    public struct Trend: Sendable {

        public let z: Double

        public let interpretation: Interpretation

        public init(z: Double, interpretation: Interpretation) {
            self.z = z
            self.interpretation = interpretation
        }
    }
}

extension Test.Benchmark.Trend {

    /// The Mann-Kendall test for a monotonic trend in `durations`, in the order given.
    public init(mannKendall durations: [Swift.Duration]) {
        let n = durations.count
        guard n >= 3 else {
            self.init(z: 0, interpretation: .none)
            return
        }

        let averaging = Sample.Averaging<Swift.Duration>.duration
        let values = durations.map { averaging.project($0) }

        var s: Int = 0
        values.indices.forEach { i in
            values[values.index(after: i)...].forEach { later in
                let diff = later - values[i]
                if diff > 0 { s += 1 } else if diff < 0 { s -= 1 }
            }
        }

        let variance = Double(n * (n - 1) * (2 * n + 5)) / 18.0

        let z =
            if s > 0 {
                (Double(s) - 1.0) / variance.squareRoot()
            } else if s < 0 {
                (Double(s) + 1.0) / variance.squareRoot()
            } else {
                0.0
            }

        let interpretation: Interpretation =
            if z > 1.96 {
                .increasing
            } else if z < -1.96 {
                .decreasing
            } else {
                .none
            }

        self.init(z: z, interpretation: interpretation)
    }

    @available(*, deprecated, message: "rewrite: init(mannKendall: $0)")
    public static func mannKendall(_ durations: [Swift.Duration]) -> Self {
        Self(mannKendall: durations)
    }
}
