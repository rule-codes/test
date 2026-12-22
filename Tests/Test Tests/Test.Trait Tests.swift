import Foundation
import Source
import Tagged
import Test
import Testing

private typealias SUT = Test::Test

extension Test::Test.Trait {
    @Suite struct `Trait Tests` {
        @Suite struct Unit {}
        @Suite struct `Edge Case` {}
    }
}

extension Test::Test.Trait.`Trait Tests`.Unit {
    @Test
    func `time limit factory`() {
        let trait = SUT.Trait.time(limit: .seconds(30))
        #expect(trait.kind == .timeLimit(.seconds(30)))
    }

    @Test
    func `tag factory`() {
        let trait = SUT.Trait.tag("smoke")
        #expect(trait.kind == .tag("smoke"))
    }

    @Test
    func `enabled factory`() {
        let trait = SUT.Trait.enabled(if: true)
        #expect(trait.kind == .enabled(true, nil))
    }

    @Test
    func `enabled factory with comment`() {
        let trait = SUT.Trait.enabled(if: false, "not ready")
        #expect(trait.kind == .enabled(false, "not ready"))
    }

    @Test
    func `disabled factory creates enabled-false`() {
        let trait = SUT.Trait.disabled("reason")
        #expect(trait.kind == .enabled(false, "reason"))
    }

    @Test
    func `bug factory`() {
        let trait = SUT.Trait.bug("BUG-123", "crashes")
        #expect(trait.kind == .bug("BUG-123", "crashes"))
    }

    @Test
    func `serialized factory`() {
        let trait = SUT.Trait.serialized
        #expect(trait.kind == .serialized)
    }

    @Test
    func `exclusive factory`() {
        let trait = SUT.Trait.exclusive(group: "db")
        #expect(trait.kind == .exclusive("db"))
    }

    @Test
    func `exclusive factory defaults to global`() {
        let trait = SUT.Trait.exclusive
        #expect(trait.kind == .exclusive("__global__"))
    }

    @Test
    func `timed factory`() {
        let trait = SUT.Trait.timed(iterations: 20, warmup: 3)
        if case .timed(let config) = trait.kind {
            #expect(config.iteration.count == 20)
            #expect(config.iteration.warmup == 3)
        } else {
            Issue.record("Expected .timed kind")
        }
    }

    @Test
    func `sourceLocation defaults to nil`() {
        let trait = SUT.Trait.tag("x")
        #expect(trait.sourceLocation == nil)
    }

    @Test
    func `sourceLocation stores when provided`() {
        let loc = Source.Location.stub(line: 42)
        let trait = SUT.Trait(kind: .serialized, sourceLocation: loc)
        #expect(trait.sourceLocation == loc)
    }
}

extension Test::Test.Trait.`Trait Tests`.`Edge Case` {
    @Test
    func `codable round-trip for tag`() throws {
        let original = SUT.Trait.tag("smoke")
        let data = try JSONEncoder().encode(original)
        let decoded = try JSONDecoder().decode(SUT.Trait.self, from: data)
        #expect(decoded == original)
    }

    @Test
    func `codable round-trip for time limit`() throws {
        let original = SUT.Trait.time(limit: .seconds(10))
        let data = try JSONEncoder().encode(original)
        let decoded = try JSONDecoder().decode(SUT.Trait.self, from: data)
        #expect(decoded == original)
    }

    @Test
    func `codable round-trip for enabled with comment`() throws {
        let original = SUT.Trait.enabled(if: false, "reason")
        let data = try JSONEncoder().encode(original)
        let decoded = try JSONDecoder().decode(SUT.Trait.self, from: data)
        #expect(decoded == original)
    }
}

extension Test::Test.Trait.`Trait Tests`.`Edge Case` {
    @Test
    func `timed with tracked allocations`() {
        let trait = SUT.Trait.timed(iterations: 5, allocations: .tracked)
        guard case .timed(let config) = trait.kind else {
            Issue.record("expected a timed trait")
            return
        }
        #expect(config.iteration.count == 5)
        #expect(config.evaluation.trackAllocations)
    }

    @Test
    func `enabled evaluates its condition once`() {
        #expect(SUT.Trait.enabled(if: 1 + 1 == 2).kind == .enabled(true, nil))
    }
}

extension Test::Test.Trait.`Trait Tests`.Unit {
    @Test(arguments: [
        (SUT.Trait.time(limit: .seconds(30)), ".timeLimit(30.0 seconds)"),
        (.tag("smoke"), ".tag(\"smoke\")"),
        (.enabled(if: true, "always"), ".enabled"),
        (.disabled(), ".disabled"),
        (.disabled("flaky"), ".disabled(\"flaky\")"),
        (.bug("B-1"), ".bug(\"B-1\")"),
        (.bug("B-1", "crashes"), ".bug(\"B-1\", \"crashes\")"),
        (.serialized, ".serialized"),
        (.exclusive(group: "db"), ".exclusive(\"db\")"),
        (.timed(iterations: 5), ".timed(iterations: 5)"),
    ])
    func `a trait describes itself as it is written`(trait: Test::Test.Trait, text: String) {
        #expect(trait.description == text)
    }
}
