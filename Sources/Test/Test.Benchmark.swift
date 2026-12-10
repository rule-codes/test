public import Sample
extension Test {

    @frozen public enum Benchmark {}
}

extension Test.Benchmark {

    public typealias Metric = Sample.Metric
}
