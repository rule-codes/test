# test

Use this package when you need a value vocabulary for what happens in a test run, independent of any particular test runner: start from Test.Event, which carries Test.ID, Test.Case, Test.Expectation, Test.Issue and Test.Text, and from Test.Trait for the declared traits.

Class: composition.

Licence: AGPL 3.0 only, or the [commercial licence](https://rule.codes/licence), from €2,000 a year.

## Install

- `.package(url: "https://github.com/rule-codes/test", branch: "main")`
- `.product(name: "Test", package: "test")`
- `.product(name: "Test Standard Library Integration", package: "test")`
- `.product(name: "Test Apple", package: "test")`
- `.product(name: "Test Differential", package: "test")`, which needs `traits: ["Differential"]` on the `.package` line

Module `Either` here has the same name as the one of pointfreeco/swift-prelude; to use both, write:

`.product(name: "Either", package: "swift-prelude", moduleAliases: ["Either": "PointFreeEither"])`

Module `Path` here has the same name as the one of mxcl/path.swift; to use both, write:

`.product(name: "Path", package: "path.swift", moduleAliases: ["Path": "MXPath"])`

Module `Path` here has the same name as the one of mxcl/swift-sh, and no alias is known to build both into one app.

Module `Tagged` here has the same name as the one of pointfreeco/swift-tagged; to use both, write:

`.product(name: "Tagged", package: "swift-tagged", moduleAliases: ["Tagged": "PointFreeTagged"])`

## Products

- `Test` (library)
- `Test Standard Library Integration` (library)
- `Test Apple` (library)
- `Test Differential` (library)

## Traits

- `Differential`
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
- `Test.Property` (struct)
- `Test.Property.Counterexample` (struct)
- `Test.Property.Failure` (enum)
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

### Test_Differential

- `Test.Differential` (enum)
- `Test.Differential.Difference` (enum)
- `Test.Differential.Libcrypto` (struct)
- `Test.Differential.Libcrypto.Algorithm` (enum)
- `Test.Differential.Libcrypto.Blowfish` (struct)
- `Test.Differential.Libcrypto.Cipher` (struct)
- `Test.Differential.Libcrypto.Cipher.Name` (enum)
- `Test.Differential.Libcrypto.Curve` (struct)
- `Test.Differential.Libcrypto.Curve.Name` (enum)
- `Test.Differential.Libcrypto.ECDSA` (struct)
- `Test.Differential.Libcrypto.Ed25519` (struct)
- `Test.Differential.Libcrypto.Error` (enum)
- `Test.Differential.Libcrypto.HKDF` (struct)
- `Test.Differential.Libcrypto.HMAC` (struct)
- `Test.Differential.Libcrypto.PBKDF2` (struct)
- `Test.Differential.Libcrypto.RSA` (struct)
- `Test.Differential.Libcrypto.RSA.Key` (struct)
- `Test.Differential.Libcrypto.RSA.Key.Exponent` (struct)
- `Test.Differential.Libcrypto.RSA.Padding` (enum)
- `Test.Differential.Libcrypto.X25519` (struct)
- `Test.Differential.Libxcrypt` (struct)
