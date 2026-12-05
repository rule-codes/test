extension Test.Benchmark {

    /// Whether a timed benchmark counts the allocations of its workload.
    public enum Allocations: Sendable, Hashable {

        case tracked

        case untracked
    }
}
