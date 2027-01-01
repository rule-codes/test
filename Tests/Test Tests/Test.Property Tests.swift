#if Property
    import Arbitrary
    import Test
    import Standard_Library_Extensions_Test_Support
    import Testing

    private typealias SUT = Test::Test

    private struct TooLarge: Swift.Error, Equatable {
        let value: Int
    }

    private func bounded(_ value: Int) throws(TooLarge) {
        guard value < 100 else { throw TooLarge(value: value) }
    }

    private func failure(
        of property: SUT.Property,
        in arbitrary: Arbitrary<Int> = .integer(in: 0...1_000)
    ) -> SUT.Property.Failure<Int, TooLarge>? {
        do throws(SUT.Property.Failure<Int, TooLarge>) {
            try property.check(arbitrary) { value throws(TooLarge) in try bounded(value) }
            return nil
        } catch {
            return error
        }
    }

    private func counterexample(_ failure: SUT.Property.Failure<Int, TooLarge>?) -> SUT.Property.Counterexample<Int, TooLarge>? {
        guard case .falsified(let counterexample) = failure else { return nil }
        return counterexample
    }

    extension Test::Test.Property {
        @Suite struct `Property Tests` {
            @Suite struct Unit {}
            @Suite struct `Edge Case` {}
        }
    }

    extension Test::Test.Property.`Property Tests`.Unit {
        @Test
        func `a body that holds runs the stated number of values`() throws {
            var runs = 0
            try SUT.Property(count: 37, seed: 1).check(.integer(in: 0...9)) { _ in runs += 1 }
            #expect(runs == 37)
        }

        @Test
        func `a failing run names its seed, the value that failed and the smallest one`() throws {
            let found = try #require(counterexample(failure(of: SUT.Property(seed: 7))))
            #expect(found.seed == 7)
            #expect(found.value >= 100)
            #expect(found.smallest == 100)
            #expect(found.reason == TooLarge(value: 100))
            #expect(
                found.description == """
                    falsified by value \(found.run) of seed 7; replay with Test.Property(seed: 7)
                    value: \(found.value)
                    smallest: 100
                    reason: \(found.reason)
                    """
            )
        }

        @Test
        func `the seed named by a failure replays that run`() throws {
            let first = try #require(counterexample(failure(of: SUT.Property())))
            let replay = try #require(counterexample(failure(of: SUT.Property(seed: first.seed))))
            #expect(replay.run == first.run)
            #expect(replay.value == first.value)
            #expect(replay.smallest == first.smallest)
        }

        @Test
        func `without a stated seed each property takes a new one`() {
            #expect(SUT.Property().seed != SUT.Property().seed)
        }

        @Test(.hang)
        func `an asynchronous body is checked and reduced as a synchronous one`() async throws {
            let expected = try #require(counterexample(failure(of: SUT.Property(seed: 7))))
            do throws(SUT.Property.Failure<Int, TooLarge>) {
                try await SUT.Property(seed: 7).check(.integer(in: 0...1_000)) { value async throws(TooLarge) in
                    try bounded(value)
                }
                Issue.record("the property held")
            } catch {
                let found = try #require(counterexample(error))
                #expect(found.value == expected.value)
                #expect(found.smallest == 100)
            }
        }
    }

    extension Test::Test.Property.`Property Tests`.`Edge Case` {
        @Test
        func `no reductions leaves the value that failed`() throws {
            let found = try #require(counterexample(failure(of: SUT.Property(seed: 7, reductions: 0))))
            #expect(found.smallest == found.value)
        }

        @Test
        func `a value that cannot be drawn fails with the seed`() throws {
            let nothing = Arbitrary<Int>.integer(in: 0...9).filter(attempts: 3) { _ in false }
            let found = try #require(failure(of: SUT.Property(seed: 5), in: nothing))
            guard case .undrawable(let error, let seed, let run) = found else {
                Issue.record("expected an undrawable value")
                return
            }
            #expect(error == .exhausted(attempts: 3))
            #expect(seed == 5)
            #expect(run == 1)
        }

        @Test(.hang)
        func `a value that cannot be drawn fails an asynchronous check too, and says which value and seed`() async throws {
            let nothing = Arbitrary<Int>.integer(in: 0...9).filter(attempts: 3) { _ in false }
            let found = try await #require(throws: SUT.Property.Failure<Int, TooLarge>.self) {
                try await SUT.Property(seed: 5).check(nothing) { value async throws(TooLarge) in try bounded(value) }
            }
            #expect(found == .undrawable(.exhausted(attempts: 3), seed: 5, run: 1))
            #expect(found.description.hasPrefix("no value 1 could be drawn from seed 5: "))
            #expect(found.description.hasSuffix("; replay with Test.Property(seed: 5)"))
        }
    }
#endif
