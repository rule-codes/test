public import Sample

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

    public struct Interpretation: Sendable, Hashable, CustomStringConvertible {

        public let rawValue: Swift::String

        public init(rawValue: Swift::String) {
            self.rawValue = rawValue
        }
    }
}

extension Test.Benchmark.Trend.Interpretation {

    public static let increasing = Self(rawValue: "increasing")

    public static let decreasing = Self(rawValue: "decreasing")

    public static let none = Self(rawValue: "none")

    public var description: Swift::String { rawValue }
}

#if !hasFeature(Embedded)
    extension Test.Benchmark.Trend.Interpretation: Codable {}
#endif

extension Test.Benchmark.Trend {

    public static func mannKendall(_ durations: [Duration]) -> Self {
        let n = durations.count
        guard n >= 3 else {
            return Self(z: 0, interpretation: .none)
        }

        let averaging = Sample.Averaging<Duration>.duration

        var s: Int = 0
        (0..<(n - 1)).forEach { i in
            let xi = averaging.project(durations[i])
            for j in (i + 1)..<n {
                let xj = averaging.project(durations[j])
                let diff = xj - xi
                if diff > 0 { s += 1 } else if diff < 0 { s -= 1 }
            }
        }

        let variance = Double(n * (n - 1) * (2 * n + 5)) / 18.0

        let z: Double
        if s > 0 {
            z = (Double(s) - 1.0) / variance.squareRoot()
        } else if s < 0 {
            z = (Double(s) + 1.0) / variance.squareRoot()
        } else {
            z = 0.0
        }

        let interpretation: Interpretation
        if z > 1.96 {
            interpretation = .increasing
        } else if z < -1.96 {
            interpretation = .decreasing
        } else {
            interpretation = .none
        }

        return Self(z: z, interpretation: interpretation)
    }
}
