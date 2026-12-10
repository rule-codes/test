public import Cardinal
public import Sample
public import Source
import Source_Standard_Library_Integration

extension Test {

    @frozen public struct Trait: Sendable, Hashable {

        public let kind: Kind

        public let sourceLocation: Source.Location?

        public init(
            kind: Kind,
            sourceLocation: Source.Location? = nil
        ) {
            self.kind = kind
            self.sourceLocation = sourceLocation
        }
    }
}

extension Test.Trait {

    public static func time(limit duration: Swift.Duration) -> Self {
        Self(kind: .timeLimit(duration))
    }

    public static func tag(_ name: String) -> Self {
        Self(kind: .tag(name))
    }

    public static func enabled(if condition: @autoclosure () -> Bool, _ comment: Test.Text? = nil) -> Self {
        Self(kind: .enabled(condition(), comment))
    }

    public static func disabled(_ comment: Test.Text? = nil) -> Self {
        Self(kind: .enabled(false, comment))
    }

    public static func bug(_ id: String, _ comment: Test.Text? = nil) -> Self {
        Self(kind: .bug(id, comment))
    }

    public static var serialized: Self {
        Self(kind: .serialized)
    }

    public static var exclusive: Self {
        exclusive(group: "__global__")
    }

    public static func exclusive(group: String) -> Self {
        Self(kind: .exclusive(group))
    }

    public static func timed(
        iterations: Cardinal = 10,
        warmup: Cardinal = 0,
        threshold: Swift.Duration? = nil,
        metric: Test.Benchmark.Metric = .median,
        baselineTolerance: Double? = nil,
        allocations: Test.Benchmark.Allocations = .untracked
    ) -> Self {
        Self(
            kind: .timed(
                .init(
                    iteration: .init(count: iterations, warmup: warmup),
                    evaluation: .init(
                        threshold: threshold,
                        metric: metric,
                        baselineTolerance: baselineTolerance,
                        trackAllocations: allocations == .tracked
                    )
                )
            )
        )
    }
}

extension Test.Trait {

    @available(*, deprecated, renamed: "time(limit:)")
    public static func timeLimit(_ duration: Swift.Duration) -> Self {
        time(limit: duration)
    }

    @_disfavoredOverload
    @available(
        *,
        deprecated,
        message: "timed(iterations:warmup:threshold:metric:baselineTolerance:allocations:) takes Cardinal counts, and allocations: .tracked or .untracked in place of trackAllocations:"
    )
    public static func timed<Integer: BinaryInteger>(
        iterations: Integer,
        warmup: Integer = 0,
        threshold: Swift.Duration? = nil,
        metric: Test.Benchmark.Metric = .median,
        baselineTolerance: Double? = nil,
        trackAllocations: Bool = false
    ) -> Self {
        Self(
            kind: .timed(
                .init(
                    iteration: .init(count: iterations, warmup: warmup),
                    evaluation: .init(
                        threshold: threshold,
                        metric: metric,
                        baselineTolerance: baselineTolerance,
                        trackAllocations: trackAllocations
                    )
                )
            )
        )
    }
}

extension Test.Trait: CustomStringConvertible {

    public var description: String {
        kind.description
    }
}

#if !hasFeature(Embedded)
    extension Test.Trait: Codable {}
#endif
