import Snapshot
import Test
import Testing

private typealias SUT = Test::Test

extension Test::Test.Snapshot.Result {
    @Suite struct `Result Tests` {
        @Suite struct Unit {}
        @Suite struct `Edge Case` {}
    }
}

extension Test::Test.Snapshot.Result.`Result Tests`.Unit {
    @Test
    func `matched is passing`() {
        let result = SUT.Snapshot.Result.matched
        #expect(result.isPassing)
        #expect(!result.isFailing)
    }

    @Test
    func `recorded is passing`() {
        let result = SUT.Snapshot.Result.recorded(path: "/snapshots/test.txt")
        #expect(result.isPassing)
        #expect(!result.isFailing)
    }

    @Test
    func `failed is failing`() {
        let diff = Snapshot::Snapshot.Difference(summary: "1 line differs")
        let result = SUT.Snapshot.Result.failed(difference: diff, referencePath: "/ref.txt")
        #expect(result.isFailing)
        #expect(!result.isPassing)
    }

    @Test
    func `missingReference is failing`() {
        let result = SUT.Snapshot.Result.missingReference(path: "/ref.txt")
        #expect(result.isFailing)
        #expect(!result.isPassing)
    }

    @Test
    func `recordedInline is failing`() {
        let result = SUT.Snapshot.Result.recordedInline(sourceFile: "/Tests/MyTest.swift")
        #expect(result.isFailing)
        #expect(!result.isPassing)
    }
}

extension Test::Test.Snapshot.Result.`Result Tests`.`Edge Case` {
    @Test
    func `description is non-empty for all cases`() {
        let cases: [SUT.Snapshot.Result] = [
            .matched,
            .recorded(path: "/p"),
            .failed(difference: .init(summary: "diff"), referencePath: "/r"),
            .missingReference(path: "/m"),
            .recordedInline(sourceFile: "/t.swift"),
        ]
        for result in cases {
            #expect(!result.description.isEmpty)
        }
    }
}
