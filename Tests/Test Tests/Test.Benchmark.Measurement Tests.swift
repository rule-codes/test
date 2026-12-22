import Foundation
import Sample
import Test
import Testing

@Suite
struct `Test.Benchmark.Measurement Tests` {
    typealias Measurement = Test::Test.Benchmark.Measurement

    static let thousand = Measurement(durations: (1...1000).reversed().map { .milliseconds($0) })
    static let empty = Measurement(durations: [])

    @Test(arguments: [
        (Sample.Metric.min, 1), (.max, 1000), (.median, 501), (.p50, 501), (.p75, 751), (.p90, 901), (.p95, 951), (.p99, 991), (.p999, 1000),
    ])
    func `a metric reads its place in the sorted durations`(metric: Sample.Metric, milliseconds: Int) {
        #expect(metric.extract(from: Self.thousand) == .milliseconds(milliseconds))
        #expect(metric.extract(from: Self.empty) == .zero)
    }

    @Test(arguments: [Self.thousand, Self.empty])
    func `each property is the metric of its name`(measurement: Measurement) {
        #expect(measurement.min == Sample.Metric.min.extract(from: measurement))
        #expect(measurement.max == Sample.Metric.max.extract(from: measurement))
        #expect(measurement.median == Sample.Metric.median.extract(from: measurement))
        #expect(measurement.mean == Sample.Metric.mean.extract(from: measurement))
        #expect(measurement.p50 == Sample.Metric.p50.extract(from: measurement))
        #expect(measurement.p75 == Sample.Metric.p75.extract(from: measurement))
        #expect(measurement.p90 == Sample.Metric.p90.extract(from: measurement))
        #expect(measurement.p95 == Sample.Metric.p95.extract(from: measurement))
        #expect(measurement.p99 == Sample.Metric.p99.extract(from: measurement))
        #expect(measurement.p999 == Sample.Metric.p999.extract(from: measurement))
    }

    @Test
    func `the mean is the sum over the count, and zero without durations`() {
        #expect(Measurement(durations: [.seconds(1), .seconds(2), .seconds(6)]).mean == .seconds(3))
        #expect(Self.empty.mean == .zero)
    }

    @Test
    func `a percentile outside 0 to 1 or without durations is zero`() {
        #expect(Self.thousand.percentile(0.25) == .milliseconds(251))
        #expect(Self.thousand.percentile(1) == .seconds(1))
        #expect(Self.thousand.percentile(1.5) == .zero)
        #expect(Self.empty.percentile(0.5) == .zero)
    }

    @Test
    func `the spread of 2, 4 and 6 seconds is 2 seconds, half the mean`() {
        let measurement = Measurement(durations: [.seconds(2), .seconds(4), .seconds(6)])
        #expect(measurement.deviation.standard == .seconds(2))
        #expect(measurement.deviation.medianAbsolute == .seconds(2))
        #expect(measurement.coefficientOfVariation == 50)
    }

    @Test
    func `without durations there is no spread`() {
        #expect(Self.empty.deviation.standard == .zero)
        #expect(Self.empty.deviation.medianAbsolute == nil)
        #expect(Self.empty.coefficientOfVariation == nil)
        #expect(Self.empty.outliers() == nil)
    }

    @Test
    func `an outlier is further from the median than the threshold allows`() {
        let measurement = Measurement(durations: [.seconds(9), .seconds(10), .seconds(11), .seconds(12), .seconds(16)])
        #expect(measurement.outliers() == 1)
        #expect(measurement.outliers(threshold: 5) == 0)
    }

    @Test
    func `measurements compare by their median`() {
        let low = Measurement(durations: [.seconds(1), .seconds(2), .seconds(9)])
        let high = Measurement(durations: [.seconds(3)])
        #expect(low < high)
        #expect(low == Measurement(durations: [.seconds(2)]))
        #expect(low != high)
    }

    @Test
    func `a measurement survives a JSON round trip with its durations in order`() throws {
        let durations: [Duration] = [.seconds(3), .milliseconds(1), .seconds(2)]
        let data = try JSONEncoder().encode(Measurement(durations: durations))
        let decoded = try JSONDecoder().decode(Measurement.self, from: data)
        #expect(decoded.durations == durations)
        #expect(decoded.median == .seconds(2))
    }

    @Test
    func `an error names the test, the metric and the durations it compared`() {
        typealias Failure = Test::Test.Benchmark.Error
        #expect(
            "\(Failure.thresholdExceeded(test: "parse", metric: .p95, expected: .seconds(1), actual: .seconds(2)))" == """
                Performance threshold exceeded in 'parse':
                Expected p95: < 1.0 seconds
                Actual p95: 2.0 seconds
                """
        )
        #expect(
            "\(Failure.regressionDetected(test: "parse", metric: .min, baseline: .seconds(1), current: .seconds(2), regression: 2, tolerance: 0.1))" == """
                Performance regression detected in 'parse':
                Baseline min: 1.0 seconds
                Current min: 2.0 seconds
                Regression: 2.0x tolerance (0.1)
                """
        )
    }

    @Test
    func `a trend describes itself by its direction`() {
        let trend = Test::Test.Benchmark.Trend(mannKendall: (1...10).map { .seconds($0) })
        #expect("\(trend.interpretation)" == "increasing")
    }
}
