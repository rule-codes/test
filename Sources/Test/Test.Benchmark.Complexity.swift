import Numeric
import Sample

extension Test.Benchmark {

    public enum Complexity {}
}

extension Test.Benchmark.Complexity {

    public static func evidence(
        from points: [(size: Int, metric: Swift.Duration)],
        classes: [Class]
    ) -> Evidence {
        let averaging = Sample.Averaging<Swift.Duration>.duration

        var data = points.map { (size: $0.size, seconds: averaging.project($0.metric)) }
        data.sort { $0.size < $1.size }

        let valid = data.filter { $0.size > 0 && $0.seconds > 0 }

        let logX = valid.map { Double.math.log2(Double($0.size)) }
        let logY = valid.map { Double.math.log2($0.seconds) }

        let logLogFit: Sample.Regression.Fit
        do throws(Sample.Regression.Error) {
            logLogFit = try Sample.Regression.linear(
                Array(zip(logX, logY).map { (x: $0, y: $1) })
            )
        } catch {
            let emptyFit = Sample.Regression.Fit(
                slope: 0,
                intercept: 0,
                rSquared: 0,
                meanSquaredError: 0
            )
            return Evidence(
                exponent: Exponent(value: 0, coefficient: 0, fit: emptyFit),
                candidates: [],
                growthRatios: [],
                monotonicity: Test.Benchmark.Trend(z: 0, interpretation: .none),
                points: valid.map { (size: $0.size, metric: Swift.Duration.seconds($0.seconds)) },
                metricCV: .infinity
            )
        }

        let exponent = Exponent(
            value: logLogFit.slope,
            coefficient: Double.math.exp2(logLogFit.intercept),
            fit: logLogFit
        )

        let seconds = valid.map { $0.seconds }
        var candidates: [Candidate.Fit] = []
        for cls in classes {
            let transformed = valid.map { cls.transform(Double($0.size)) }
            let fit = Self.fit(x: transformed, y: seconds)

            var logSizesForExp: [Double] = []
            var logTransformsForExp: [Double] = []
            for i in valid.indices {
                let t = transformed[i]
                if t > 0 {
                    logSizesForExp.append(logX[i])
                    logTransformsForExp.append(Double.math.log2(t))
                }
            }
            let effectiveExp: Double
            if logTransformsForExp.count >= 2 {
                effectiveExp = Self.fit(x: logSizesForExp, y: logTransformsForExp).slope
            } else {
                effectiveExp = cls.theoreticalExponent ?? 0
            }

            candidates.append(
                Candidate.Fit(
                    complexity: cls,
                    regression: fit,
                    effectiveExponent: effectiveExp
                )
            )
        }
        candidates.sort { $0.regression.rSquared > $1.regression.rSquared }

        var growthRatios: [Double] = []
        (1..<valid.count).forEach { i in
            guard valid[i - 1].seconds > 0 else { return }
            growthRatios.append(valid[i].seconds / valid[i - 1].seconds)
        }

        let durations = valid.map { Swift.Duration.seconds($0.seconds) }
        let monotonicity = Test.Benchmark.Trend(mannKendall: durations)

        let metricCV: Double
        do {
            let mean = seconds.reduce(0, +) / Double(seconds.count)
            if mean > 0 {

                let variance =
                    seconds.reduce(0.0) { $0 + ($1 - mean) * ($1 - mean) }
                    / Double(seconds.dropLast().count)
                metricCV = variance.squareRoot() / mean
            } else {
                metricCV = .infinity
            }
        }

        return Evidence(
            exponent: exponent,
            candidates: candidates,
            growthRatios: growthRatios,
            monotonicity: monotonicity,
            points: valid.map { (size: $0.size, metric: Swift.Duration.seconds($0.seconds)) },
            metricCV: metricCV
        )
    }

    /// The least-squares fit of `y` on `x`, for at least two points.
    ///
    /// When every `x` is equal, as for the constant class, `y` does not
    /// depend on `x`, and the best fit is the horizontal line through the
    /// mean of `y`, which explains none of its variance.
    private static func fit(x: [Double], y: [Double]) -> Sample.Regression.Fit {
        do {
            return try Sample.Regression.linear(Array(zip(x, y).map { (x: $0, y: $1) }))
        } catch {
            let n = Double(y.count)
            let mean = y.reduce(0, +) / n
            let sumOfSquares = y.reduce(0.0) { $0 + ($1 - mean) * ($1 - mean) }
            return Sample.Regression.Fit(
                slope: 0,
                intercept: mean,
                rSquared: 0,
                meanSquaredError: sumOfSquares / (n - 1)
            )
        }
    }
}
