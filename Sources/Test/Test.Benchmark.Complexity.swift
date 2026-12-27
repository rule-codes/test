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

        let valid = points.lazy
            .map { (size: $0.size, metric: $0.metric, seconds: averaging.project($0.metric)) }
            .filter { $0.size > 0 && $0.seconds > 0 }
            .sorted { $0.size < $1.size }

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
                points: valid.map { (size: $0.size, metric: $0.metric) },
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
            for (logSize, value) in zip(logX, transformed) where value > 0 {
                logSizesForExp.append(logSize)
                logTransformsForExp.append(Double.math.log2(value))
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

        let growthRatios = zip(seconds, seconds.dropFirst()).map { $1 / $0 }

        let durations = valid.map { $0.metric }
        let monotonicity = Test.Benchmark.Trend(mannKendall: durations)

        let mean = seconds.reduce(0, +) / Double(seconds.count)
        let variance =
            seconds.reduce(0.0) { $0 + ($1 - mean) * ($1 - mean) }
            / Double(seconds.dropLast().count)

        return Evidence(
            exponent: exponent,
            candidates: candidates,
            growthRatios: growthRatios,
            monotonicity: monotonicity,
            points: valid.map { (size: $0.size, metric: $0.metric) },
            metricCV: variance.squareRoot() / mean
        )
    }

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
