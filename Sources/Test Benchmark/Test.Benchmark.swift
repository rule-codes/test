#if Benchmark
    public import Benchmark
    public import Test

    extension Test.Benchmark {
        public static func assert(
            _ comparison: Benchmark::Benchmark.Comparison,
            association: Association,
            recorder: @Sendable (Test.Issue) -> Void
        ) {
            switch comparison {
            case .improved, .unchanged: return

            case .regressed:
                recorder(
                    Test.Issue(
                        kind: .unconditional(Test.Text("Benchmark regressed: \(association.name)")),
                        sourceLocation: association.source
                    )
                )

            case .inconclusive:
                recorder(
                    Test.Issue(
                        kind: .system(Test.Text("Benchmark is inconclusive: \(association.name)")),
                        sourceLocation: association.source,
                        isKnown: true
                    )
                )
            }
        }
    }

    extension Test.Benchmark {
        public static func measure<WorkloadState: Sendable, WorkloadFailure: Swift.Error, ProbeState: Sendable, Observation: Sendable, ProbeFailure: Swift.Error>(
            plan: Benchmark::Benchmark.Plan,
            workload: Benchmark::Benchmark.Workload<WorkloadState, WorkloadFailure>,
            probe: Benchmark::Benchmark.Probe<ProbeState, Observation, ProbeFailure>,
            association: Association,
            recorder: @Sendable (Test.Issue) -> Void
        ) -> Benchmark::Benchmark.Receipt<Observation>? {
            do throws(Benchmark::Benchmark.Execution.Failure<WorkloadFailure, ProbeFailure>) {
                return try Benchmark::Benchmark.run(plan: plan, workload: workload, probe: probe)
            } catch {
                #if hasFeature(Embedded)
                    let type = "Benchmark.Execution.Failure"
                #else
                    let type = String(reflecting: Swift.type(of: error))
                #endif
                recorder(
                    Test.Issue(
                        kind: .errorCaught(
                            type: type,
                            description: Test.Text("Benchmark failed: \(association.name): \(error)")
                        ),
                        sourceLocation: association.source
                    )
                )
                return nil
            }
        }
    }
#endif
