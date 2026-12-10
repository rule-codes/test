extension Test.Benchmark {

    @frozen public enum Allocations: Sendable, Hashable {

        case tracked

        case untracked
    }
}
