#if Benchmark
    public import Benchmark
    public import Test

    #if hasFeature(Embedded)
        public import _Concurrency
    #endif

    extension Test.Benchmark {
        @frozen public struct Modifier<WorkloadState: Sendable, WorkloadFailure: Swift.Error, ProbeState: Sendable, Observation: Sendable, ProbeFailure: Swift.Error>: Sendable {
            public let plan: Benchmark::Benchmark.Plan
            public let workload: Benchmark::Benchmark.Workload<WorkloadState, WorkloadFailure>
            public let probe: Benchmark::Benchmark.Probe<ProbeState, Observation, ProbeFailure>
            public let association: Association
            public let recorder: @Sendable (Test.Issue) -> Void
            public let evaluation: @Sendable (Benchmark::Benchmark.Receipt<Observation>) -> Benchmark::Benchmark.Comparison

            public init(
                plan: Benchmark::Benchmark.Plan,
                workload: Benchmark::Benchmark.Workload<WorkloadState, WorkloadFailure>,
                probe: Benchmark::Benchmark.Probe<ProbeState, Observation, ProbeFailure>,
                association: Association,
                recorder: @escaping @Sendable (Test.Issue) -> Void,
                evaluation: @escaping @Sendable (Benchmark::Benchmark.Receipt<Observation>) -> Benchmark::Benchmark.Comparison = { _ in .unchanged }
            ) {
                self.plan = plan
                self.workload = workload
                self.probe = probe
                self.association = association
                self.recorder = recorder
                self.evaluation = evaluation
            }
        }
    }

    extension Test.Benchmark.Modifier {
        public func apply<R: ~Copyable, E: Swift.Error>(
            isolation: isolated (any Actor)?,
            operation: @isolated(any) () async throws(E) -> sending R
        ) async throws(E) -> sending R {
            try await operation()
        }

        public func scope<E: Swift.Error>(
            isolation: isolated (any Actor)?,
            operation: @isolated(any) () async throws(E) -> sending Void
        ) async throws(E) {
            try await operation()
            guard
                let receipt = Test.Benchmark.measure(
                    plan: plan,
                    workload: workload,
                    probe: probe,
                    association: association,
                    recorder: recorder
                )
            else { return }
            Test.Benchmark.assert(evaluation(receipt), association: association, recorder: recorder)
        }
    }
#endif
