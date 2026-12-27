import Sample

extension Test.Benchmark {

    @frozen public struct Trend {

        public let z: Double

        public let interpretation: Interpretation

        public init(z: Double, interpretation: Interpretation) {
            self.z = z
            self.interpretation = interpretation
        }
    }
}

extension Test.Benchmark.Trend {

    public init(mannKendall durations: [Swift.Duration]) {
        let n = durations.count
        guard n >= 3 else {
            self.init(z: 0, interpretation: .none)
            return
        }

        let averaging = Sample.Averaging<Swift.Duration>.duration
        var earlier: [Double] = []
        earlier.reserveCapacity(n)
        var s = 0.0

        for duration in durations {
            let value = averaging.project(duration)
            for past in earlier {
                if value > past { s += 1 } else if value < past { s -= 1 }
            }
            earlier.append(value)
        }

        let size = Double(n)
        let variance = size * (size - 1) * (2 * size + 5) / 18

        let z =
            if s > 0 {
                (s - 1.0) / variance.squareRoot()
            } else if s < 0 {
                (s + 1.0) / variance.squareRoot()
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
}

extension Test.Benchmark.Trend: Swift.Equatable {}
extension Test.Benchmark.Trend: Swift.Hashable {}
