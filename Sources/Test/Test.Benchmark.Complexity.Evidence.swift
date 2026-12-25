import Product_Macro

extension Test.Benchmark.Complexity {

    @Memberwise
    @frozen public struct Evidence {

        public let exponent: Exponent

        public let candidates: [Candidate.Fit]

        public let growthRatios: [Double]

        public let monotonicity: Test.Benchmark.Trend

        public let points: [(size: Int, metric: Duration)]

        public let metricCV: Double
    }
}
