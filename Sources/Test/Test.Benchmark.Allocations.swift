extension Test.Benchmark {

    @frozen public enum Allocations: Hashable {

        case tracked

        case untracked
    }
}
