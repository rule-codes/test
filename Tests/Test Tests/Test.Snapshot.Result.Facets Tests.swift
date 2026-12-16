import Snapshot
import Test
import Testing

private typealias SUT = Test::Test

@Suite
struct `Facets Tests` {
    @Suite struct Unit {}
}

extension `Facets Tests`.Unit {

    @Test func `result all passing is passing`() {
        let result = SUT.Snapshot.Result.Facets(
            primary: .matched,
            facets: [
                (name: "text", result: .matched),
                (name: "lines", result: .recorded(path: "/tmp/x")),
            ]
        )
        #expect(result.isPassing)
        #expect(!result.isFailing)
    }

    @Test func `result primary failing is failing`() {
        let result = SUT.Snapshot.Result.Facets(
            primary: .missingReference(path: "/tmp/ref"),
            facets: [(name: "text", result: .matched)]
        )
        #expect(!result.isPassing)
        #expect(result.isFailing)
    }

    @Test func `result facet failing is failing`() {
        let result = SUT.Snapshot.Result.Facets(
            primary: .matched,
            facets: [
                (name: "ok", result: .matched),
                (
                    name: "bad",
                    result: .failed(
                        difference: .init(summary: "diff"),
                        referencePath: "/ref"
                    )
                ),
            ]
        )
        #expect(!result.isPassing)
        #expect(result.isFailing)
    }

    @Test func `result empty facets with passing primary is passing`() {
        let result = SUT.Snapshot.Result.Facets(
            primary: .matched,
            facets: []
        )
        #expect(result.isPassing)
        #expect(!result.isFailing)
    }
}
