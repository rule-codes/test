# test

Use this package when you need a value vocabulary for what happens in a test run, independent of any particular test runner: start from Test.Event, which carries Test.ID, Test.Case, Test.Expectation, Test.Issue and Test.Text, and from Test.Trait for the declared traits.

Class: composition.

Licence: AGPL 3.0 only, or the [commercial licence](https://rule.codes/licence), from €1,000 a year.

## Install

- `.package(url: "https://github.com/rule-codes/test", branch: "main")`
- `.product(name: "Test", package: "test")`
- `.product(name: "Test Standard Library Integration", package: "test")`
- `.product(name: "Test Apple", package: "test")`

## Products

- `Test` (library)
- `Test Standard Library Integration` (library)
- `Test Apple` (library)

## Traits

- `Property`
- `Text`

## Platforms

- macOS 27
- iOS 27
- tvOS 27
- watchOS 27
- visionOS 27

## Interface

### Test

- `Test` (enum)
- `Test.Attachment` (struct)
- `Test.Attachment.Collector` (class)
- `Test.Benchmark` (enum)
- `Test.Benchmark.Allocations` (enum)
- `Test.Benchmark.Complexity` (enum)
- `Test.Benchmark.Complexity.Candidate` (enum)
- `Test.Benchmark.Complexity.Candidate.Fit` (struct)
- `Test.Benchmark.Complexity.Class` (enum)
- `Test.Benchmark.Complexity.Evidence` (struct)
- `Test.Benchmark.Complexity.Exponent` (struct)
- `Test.Benchmark.Configuration` (struct)
- `Test.Benchmark.Error` (enum)
- `Test.Benchmark.Evaluation` (struct)
- `Test.Benchmark.Iteration` (struct)
- `Test.Benchmark.Measurement` (struct)
- `Test.Benchmark.Measurement.Deviation` (struct)
- `Test.Benchmark.Metric` (typealias)
- `Test.Benchmark.Trend` (struct)
- `Test.Benchmark.Trend.Interpretation` (struct)
- `Test.Case` (struct)
- `Test.Case.ID` (typealias)
- `Test.Event` (struct)
- `Test.Event.Identifier` (struct)
- `Test.Event.Kind` (typealias)
- `Test.Event.Result` (enum)
- `Test.Event.Scope` (struct)
- `Test.Expectation` (struct)
- `Test.Expectation.Failure` (struct)
- `Test.Expectation.ID` (typealias)
- `Test.Expression` (struct)
- `Test.Expression.ID` (typealias)
- `Test.Expression.Value` (struct)
- `Test.ID` (struct)
- `Test.Issue` (struct)
- `Test.Issue.Kind` (enum)
- `Test.Issue.Severity` (enum)
- `Test.Property` (struct, trait `Property`)
- `Test.Property.Counterexample` (struct, trait `Property`)
- `Test.Property.Failure` (enum, trait `Property`)
- `Test.Snapshot` (enum)
- `Test.Snapshot.Diff` (enum)
- `Test.Snapshot.Inline` (enum)
- `Test.Snapshot.Recording` (enum)
- `Test.Snapshot.Recordings` (struct)
- `Test.Snapshot.Recordings.Comparison` (struct)
- `Test.Snapshot.Result` (enum)
- `Test.Snapshot.Result.Facets` (struct)
- `Test.Text` (struct)
- `Test.Text.Segment` (struct)
- `Test.Text.Segment.Style` (enum)
- `Test.Trait` (struct)
- `Test.Trait.Kind` (enum)

### Test_Apple

- `Test.Apple` (enum)
- `Test.Apple.Deadline` (struct)
- `Test.Apple.Recorder` (struct)

## Property

With the trait `Property`, a test runs on many values made from a seed (`Arbitrary`, rule-codes/arbitrary). With `Text` as well, `Test Apple` records one issue for a failing run, with the seed, the value that failed and the smallest value that still fails:

```swift
await Test.Property(count: 100).expect(.integer(in: 0...1_000)) { value in
    #expect(value < 100)
}
```

`Test.Property(seed:)` with the named seed replays that run; `reductions: 0` turns reducing off. Without a test library, `check(_:_:)` throws `Test.Property.Failure`.
