import Sample
import Tagged
import Test
import Testing

private typealias SUT = Test::Test

extension Test::Test.Benchmark.Complexity {
    @Suite struct `Complexity Tests` {
        @Suite struct Unit {}
        @Suite struct `Edge Case` {}
    }
}

extension Test::Test.Benchmark.Complexity.Class {
    @Suite struct `Class Tests` {
        @Suite struct Unit {}
    }
}

extension Test::Test.Benchmark.Complexity.Class.`Class Tests`.Unit {

    @Test
    func `comparable ordering matches growth rate`() {
        let classes: [SUT.Benchmark.Complexity.Class] = [
            .constant, .logarithmic, .squareRoot, .linear,
            .linearithmic, .quadratic, .cubic, .exponential,
        ]
        for i in classes.indices.dropLast() {
            #expect(classes[i] < classes[i + 1])
        }
    }

    @Test
    func `constant transform returns 1`() {
        #expect(SUT.Benchmark.Complexity.Class.constant.transform(100) == 1.0)
        #expect(SUT.Benchmark.Complexity.Class.constant.transform(1_000_000) == 1.0)
    }

    @Test
    func `linear transform returns n`() {
        #expect(SUT.Benchmark.Complexity.Class.linear.transform(42) == 42.0)
    }

    @Test
    func `quadratic transform returns n squared`() {
        #expect(SUT.Benchmark.Complexity.Class.quadratic.transform(10) == 100.0)
    }

    @Test
    func `theoretical exponents for power laws`() {
        #expect(SUT.Benchmark.Complexity.Class.constant.theoreticalExponent == 0.0)
        #expect(SUT.Benchmark.Complexity.Class.squareRoot.theoreticalExponent == 0.5)
        #expect(SUT.Benchmark.Complexity.Class.linear.theoreticalExponent == 1.0)
        #expect(SUT.Benchmark.Complexity.Class.quadratic.theoreticalExponent == 2.0)
        #expect(SUT.Benchmark.Complexity.Class.cubic.theoreticalExponent == 3.0)
    }

    @Test
    func `non-power-law classes have nil exponent`() {
        #expect(SUT.Benchmark.Complexity.Class.logarithmic.theoreticalExponent == nil)
        #expect(SUT.Benchmark.Complexity.Class.linearithmic.theoreticalExponent == nil)
        #expect(SUT.Benchmark.Complexity.Class.exponential.theoreticalExponent == nil)
    }
}

extension Test::Test.Benchmark.Complexity.`Complexity Tests`.Unit {

    @Test
    func `linear data produces exponent near 1`() {

        let sizes = [100, 1_000, 10_000, 100_000]
        let points: [(size: Int, metric: Swift.Duration)] = sizes.map { n in
            (size: n, metric: Swift.Duration.milliseconds(n / 10))
        }

        let evidence = SUT.Benchmark.Complexity.evidence(
            from: points,
            classes: [.constant, .logarithmic, .linear, .linearithmic, .quadratic]
        )

        #expect(abs(evidence.exponent.value - 1.0) < 0.15)
        #expect(evidence.exponent.fit.rSquared > 0.99)
        #expect(evidence.candidates.first?.complexity == .linear)

        #expect(
            evidence.monotonicity.interpretation == .increasing
                || evidence.monotonicity.interpretation == .none
        )
    }

    @Test
    func `quadratic data produces exponent near 2`() {

        let sizes = [100, 1_000, 10_000]
        let points: [(size: Int, metric: Swift.Duration)] = sizes.map { n in
            let seconds = Double(n) * Double(n) * 1e-9
            return (size: n, metric: Swift.Duration.seconds(seconds))
        }

        let evidence = SUT.Benchmark.Complexity.evidence(
            from: points,
            classes: [.linear, .linearithmic, .quadratic, .cubic]
        )

        #expect(abs(evidence.exponent.value - 2.0) < 0.15)
        #expect(evidence.candidates.first?.complexity == .quadratic)
    }

    @Test
    func `cubic data produces exponent near 3`() {
        let sizes = [10, 100, 1_000]
        let points: [(size: Int, metric: Swift.Duration)] = sizes.map { n in
            let seconds = Double(n) * Double(n) * Double(n) * 1e-12
            return (size: n, metric: Swift.Duration.seconds(seconds))
        }

        let evidence = SUT.Benchmark.Complexity.evidence(
            from: points,
            classes: [.linear, .quadratic, .cubic]
        )

        #expect(abs(evidence.exponent.value - 3.0) < 0.15)
        #expect(evidence.candidates.first?.complexity == .cubic)
    }

    @Test
    func `growth ratios are computed`() {
        let sizes = [100, 200, 400]
        let points: [(size: Int, metric: Swift.Duration)] = sizes.map { n in
            (size: n, metric: Swift.Duration.milliseconds(n))
        }

        let evidence = SUT.Benchmark.Complexity.evidence(
            from: points,
            classes: [.linear]
        )

        #expect(evidence.growthRatios.count == 2)
        #expect(abs(evidence.growthRatios[0] - 2.0) < 0.01)
        #expect(abs(evidence.growthRatios[1] - 2.0) < 0.01)
    }

    @Test
    func `effective exponent matches theoretical for power laws`() {
        let sizes = [100, 1_000, 10_000, 100_000]
        let points: [(size: Int, metric: Swift.Duration)] = sizes.map { n in
            let seconds = Double(n) * Double(n) * 1e-9
            return (size: n, metric: Swift.Duration.seconds(seconds))
        }

        let evidence = SUT.Benchmark.Complexity.evidence(
            from: points,
            classes: [.linear, .quadratic, .cubic]
        )

        let quadratic = evidence.candidates.first { $0.complexity == .quadratic }
        #expect(quadratic != nil)
        #expect(abs(quadratic!.effectiveExponent - 2.0) < 0.01)

        let linear = evidence.candidates.first { $0.complexity == .linear }
        #expect(abs(linear!.effectiveExponent - 1.0) < 0.01)

        let cubic = evidence.candidates.first { $0.complexity == .cubic }
        #expect(abs(cubic!.effectiveExponent - 3.0) < 0.01)
    }

    @Test
    func `effective exponent for non-power-law classes`() {
        let sizes = [100, 1_000, 10_000, 100_000]
        let points: [(size: Int, metric: Swift.Duration)] = sizes.map { n in
            (size: n, metric: Swift.Duration.milliseconds(n / 10))
        }

        let evidence = SUT.Benchmark.Complexity.evidence(
            from: points,
            classes: [.logarithmic, .linearithmic]
        )

        let logarithmic = evidence.candidates.first { $0.complexity == .logarithmic }
        #expect(logarithmic!.effectiveExponent > 0)
        #expect(logarithmic!.effectiveExponent < 0.5)

        let linearithmic = evidence.candidates.first { $0.complexity == .linearithmic }
        #expect(linearithmic!.effectiveExponent > 1.0)
        #expect(linearithmic!.effectiveExponent < 1.3)
    }

    @Test
    func `metric CV is near zero for constant durations`() {
        let sizes = [100, 1_000, 10_000, 100_000]
        let points: [(size: Int, metric: Swift.Duration)] = sizes.map { n in
            (size: n, metric: Swift.Duration.milliseconds(50))
        }

        let evidence = SUT.Benchmark.Complexity.evidence(
            from: points,
            classes: [.constant, .linear]
        )

        #expect(evidence.metricCV < 1e-10)
    }

    @Test
    func `candidates sorted by R squared descending`() {
        let sizes = [100, 1_000, 10_000, 100_000]
        let points: [(size: Int, metric: Swift.Duration)] = sizes.map { n in
            (size: n, metric: Swift.Duration.milliseconds(n / 10))
        }

        let evidence = SUT.Benchmark.Complexity.evidence(
            from: points,
            classes: [.constant, .logarithmic, .linear, .quadratic]
        )

        for i in evidence.candidates.indices.dropLast() {
            #expect(
                evidence.candidates[i].regression.rSquared
                    >= evidence.candidates[i + 1].regression.rSquared
            )
        }
    }
}

extension Test::Test.Benchmark.Complexity.`Complexity Tests`.`Edge Case` {

    @Test
    func `single point returns degenerate evidence`() {
        let points: [(size: Int, metric: Swift.Duration)] = [
            (size: 100, metric: Swift.Duration.milliseconds(10))
        ]

        let evidence = SUT.Benchmark.Complexity.evidence(
            from: points,
            classes: [.linear]
        )

        #expect(evidence.candidates.isEmpty)
        #expect(evidence.growthRatios.isEmpty)
        #expect(evidence.exponent.value == 0)
    }

    @Test
    func `zero duration points are filtered`() {
        let points: [(size: Int, metric: Swift.Duration)] = [
            (size: 100, metric: .zero),
            (size: 1_000, metric: Swift.Duration.milliseconds(10)),
            (size: 10_000, metric: Swift.Duration.milliseconds(100)),
            (size: 100_000, metric: Swift.Duration.milliseconds(1000)),
        ]

        let evidence = SUT.Benchmark.Complexity.evidence(
            from: points,
            classes: [.linear]
        )

        #expect(evidence.points.count == 3)
    }

    @Test
    func `unsorted input is handled`() {
        let points: [(size: Int, metric: Swift.Duration)] = [
            (size: 10_000, metric: Swift.Duration.milliseconds(100)),
            (size: 100, metric: Swift.Duration.milliseconds(1)),
            (size: 1_000, metric: Swift.Duration.milliseconds(10)),
        ]

        let evidence = SUT.Benchmark.Complexity.evidence(
            from: points,
            classes: [.linear]
        )

        #expect(evidence.points[0].size < evidence.points[1].size)
        #expect(evidence.points[1].size < evidence.points[2].size)
    }

    @Test
    func `empty input returns degenerate evidence`() {
        let points: [(size: Int, metric: Swift.Duration)] = []

        let evidence = SUT.Benchmark.Complexity.evidence(
            from: points,
            classes: [.linear, .quadratic]
        )

        #expect(evidence.candidates.isEmpty)
        #expect(evidence.growthRatios.isEmpty)
        #expect(evidence.exponent.value == 0)
        #expect(evidence.points.isEmpty)
        #expect(evidence.metricCV == .infinity)
    }

    @Test
    func `a single distinct size returns degenerate evidence`() {
        let points: [(size: Int, metric: Swift.Duration)] = [
            (size: 100, metric: Swift.Duration.milliseconds(1)),
            (size: 100, metric: Swift.Duration.milliseconds(2)),
        ]

        let evidence = SUT.Benchmark.Complexity.evidence(
            from: points,
            classes: [.linear, .quadratic]
        )

        #expect(evidence.candidates.isEmpty)
        #expect(evidence.exponent.value == 0)
        #expect(evidence.points.count == 2)
    }

    @Test
    func `the constant class fits the horizontal line through the mean`() throws {
        let points: [(size: Int, metric: Swift.Duration)] = [
            (size: 100, metric: Swift.Duration.seconds(1)),
            (size: 1_000, metric: Swift.Duration.seconds(2)),
            (size: 10_000, metric: Swift.Duration.seconds(3)),
        ]

        let evidence = SUT.Benchmark.Complexity.evidence(
            from: points,
            classes: [.constant]
        )

        let candidate = try #require(evidence.candidates.first)
        #expect(candidate.regression.slope == 0)
        #expect(abs(candidate.regression.intercept - 2) < 0.000_001)
        #expect(candidate.regression.rSquared == 0)
        #expect(candidate.regression.meanSquaredError.isFinite)
        #expect(candidate.effectiveExponent == 0)
    }
}

extension Test::Test.Benchmark.Complexity.Class.`Class Tests`.Unit {
    @Test
    func `a class describes itself by its name`() {
        #expect("\(SUT.Benchmark.Complexity.Class.linearithmic)" == "linearithmic")
    }
}

extension Test::Test.Benchmark.Complexity.`Complexity Tests`.`Edge Case` {
    @Test
    func `a class with one usable size and no exponent of its own has the exponent 0`() throws {
        let evidence = SUT.Benchmark.Complexity.evidence(
            from: [(size: 1, metric: .seconds(1)), (size: 2, metric: .seconds(2))],
            classes: [.logarithmic]
        )
        #expect(try #require(evidence.candidates.first).effectiveExponent == 0)
    }
}
