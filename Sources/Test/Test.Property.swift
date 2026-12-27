#if Property
    public import Arbitrary
    public import Cardinal
    internal import Random

    extension Test {
        @frozen public struct Property: Hashable {
            public let count: Cardinal

            public let seed: UInt64

            public let reductions: Cardinal

            public init(
                count: Cardinal = 100,
                seed: UInt64 = .random(in: .min ... .max),
                reductions: Cardinal = 10_000
            ) {
                self.count = count
                self.seed = seed
                self.reductions = reductions
            }
        }
    }

    extension Test.Property {
        public func check<Value: Sendable, Reason: Swift.Error>(
            _ arbitrary: Arbitrary<Value>,
            _ body: (Value) throws(Reason) -> Void
        ) throws(Failure<Value, Reason>) {
            var source = Random.Seeded(seed: seed)
            var run = Cardinal.zero
            while run < count {
                run = run.add.saturating(.one)
                let draw: Arbitrary<Value>.Draw
                do throws(Arbitrary<Value>.Error) {
                    draw = try arbitrary.draw(using: &source)
                } catch {
                    throw .undrawable(error, seed: seed, run: run)
                }
                do throws(Reason) {
                    try body(draw.value)
                } catch {
                    var reason = error
                    let search = draw.smallest(within: reductions) { candidate in
                        do throws(Reason) {
                            try body(candidate)
                            return false
                        } catch {
                            reason = error
                            return true
                        }
                    }
                    throw .falsified(Counterexample(seed: seed, run: run, value: draw.value, smallest: search.value, reason: reason))
                }
            }
        }

        public func check<Value: Sendable, Reason: Swift.Error>(
            _ arbitrary: Arbitrary<Value>,
            _ body: (Value) async throws(Reason) -> Void
        ) async throws(Failure<Value, Reason>) {
            var source = Random.Seeded(seed: seed)
            var run = Cardinal.zero
            while run < count {
                run = run.add.saturating(.one)
                let draw: Arbitrary<Value>.Draw
                do throws(Arbitrary<Value>.Error) {
                    draw = try arbitrary.draw(using: &source)
                } catch {
                    throw .undrawable(error, seed: seed, run: run)
                }
                do throws(Reason) {
                    try await body(draw.value)
                } catch {
                    var reason = error
                    var search = Arbitrary.Search(draw, within: reductions)
                    while let candidate = search.candidate {
                        do throws(Reason) {
                            try await body(candidate)
                            search.reject()
                        } catch {
                            reason = error
                            search.accept()
                        }
                    }
                    throw .falsified(Counterexample(seed: seed, run: run, value: draw.value, smallest: search.value, reason: reason))
                }
            }
        }
    }
#endif
