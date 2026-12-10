extension Test.Benchmark.Trend {

    @frozen public struct Interpretation: Sendable, Hashable, CustomStringConvertible {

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
