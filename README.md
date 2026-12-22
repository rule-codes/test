# test

Use this package when you need a value vocabulary for what happens in a test run, independent of any particular test runner: start from Test.Event, which carries Test.ID, Test.Case, Test.Expectation, Test.Issue and Test.Text, and from Test.Trait for the declared traits.

Class: atom.

Licence: AGPL 3.0 only, or the [commercial licence](https://rule.codes/licence), from €1,000 a year.

## Install

- `.package(url: "https://github.com/rule-codes/test", branch: "main")`
- `.product(name: "Test", package: "test")`
- `.product(name: "Test Standard Library Integration", package: "test")`
- `.product(name: "Test Benchmark", package: "test")`
- `.product(name: "Test Apple", package: "test")`

## Products

- `Test` (library)
- `Test Standard Library Integration` (library)
- `Test Benchmark` (library)
- `Test Apple` (library)

## Traits

- `Benchmark`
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
- `Test.Snapshot` (enum)
- `Test.Snapshot.Diff` (enum)
- `Test.Snapshot.Inline` (enum)
- `Test.Snapshot.Recording` (enum)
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

### Test_Benchmark

- `Test.Benchmark.Association` (struct)
- `Test.Benchmark.Modifier` (struct)
