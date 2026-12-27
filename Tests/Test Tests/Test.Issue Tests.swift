import Foundation
import Source
import Tagged
import Test
import Testing

private typealias SUT = Test::Test

extension Test::Test.Issue {
    @Suite struct `Issue Tests` {
        @Suite struct Unit {}
        @Suite struct `Edge Case` {}
    }
}

extension Test::Test.Issue.`Issue Tests`.Unit {
    @Test
    func `init with kind only`() {
        let issue = SUT.Issue(kind: .unconditional("something wrong"))
        #expect(issue.sourceLocation == nil)
        #expect(!issue.isKnown)
        #expect(issue.context == nil)
        #expect(issue.severity == .error)
    }

    @Test
    func `a warning keeps its severity and says so`() {
        let issue = SUT.Issue(kind: .unconditional("heads up"), severity: .warning)
        #expect(issue.severity == .warning)
        #expect(issue.description == "Unconditional failure: heads up (warning)")
        #expect(SUT.Issue.Severity.warning < .error)
    }

    @Test
    func `init with all parameters`() {
        let loc = Source.Location.stub(line: 42)
        let issue = SUT.Issue(
            kind: .unconditional("msg"),
            sourceLocation: loc,
            isKnown: true,
            context: "during setup"
        )
        #expect(issue.sourceLocation == loc)
        #expect(issue.isKnown)
        #expect(issue.context?.plain == "during setup")
    }

    @Test
    func `unconditional kind`() {
        let issue = SUT.Issue(kind: .unconditional("forced fail"))
        #expect(issue.kind == .unconditional("forced fail"))
    }

    @Test
    func `expectationFailed kind`() {
        let issue = SUT.Issue(kind: .expectationFailed(7))
        #expect(issue.kind == .expectationFailed(7))
    }

    @Test
    func `confirmationMiscounted kind`() {
        let issue = SUT.Issue(kind: .confirmationMiscounted(actual: 3, expected: 1))
        #expect(issue.kind == .confirmationMiscounted(actual: 3, expected: 1))
    }

    @Test
    func `errorCaught kind`() {
        let issue = SUT.Issue(kind: .errorCaught(type: "IOError", description: "file not found"))
        #expect(issue.kind == .errorCaught(type: "IOError", description: "file not found"))
    }

    @Test
    func `timeLimitExceeded kind`() {
        let issue = SUT.Issue(kind: .timeLimitExceeded(limit: .seconds(30)))
        #expect(issue.kind == .timeLimitExceeded(limit: .seconds(30)))
    }

    @Test
    func `knownIssueNotRecorded kind`() {
        let issue = SUT.Issue(kind: .knownIssueNotRecorded)
        #expect(issue.kind == .knownIssueNotRecorded)
    }

    @Test
    func `apiMisused kind`() {
        let issue = SUT.Issue(kind: .apiMisused("wrong usage"))
        #expect(issue.kind == .apiMisused("wrong usage"))
    }

    @Test
    func `system kind`() {
        let issue = SUT.Issue(kind: .system("internal error"))
        #expect(issue.kind == .system("internal error"))
    }
}

extension Test::Test.Issue.`Issue Tests`.`Edge Case` {
    @Test
    func `codable round-trip`() throws {
        let original = SUT.Issue(
            kind: .errorCaught(type: "E", description: "msg"),
            sourceLocation: .stub(line: 10),
            isKnown: true,
            context: "ctx"
        )
        let data = try JSONEncoder().encode(original)
        let decoded = try JSONDecoder().decode(SUT.Issue.self, from: data)
        #expect(decoded == original)
    }
}

extension Test::Test.Issue.`Issue Tests`.Unit {
    @Test(
        arguments: [
            (.unconditional("lost"), "Unconditional failure: lost"),
            (.expectationFailed(7), "Expectation failed (id: 7)"),
            (.confirmationMiscounted(actual: 1, expected: 2), "Confirmation miscounted: expected 2, got 1"),
            (.errorCaught(type: "IOError", description: "no file"), "Error caught (IOError): no file"),
            (.timeLimitExceeded(limit: .seconds(3)), "Time limit exceeded: 3.0 seconds"),
            (.knownIssueNotRecorded, "Known issue was not recorded"),
            (.apiMisused("twice"), "API misuse: twice"),
            (.system("full disk"), "System error: full disk"),
        ] as [(Test::Test.Issue.Kind, String)]
    )
    func `each kind of issue describes what happened`(kind: Test::Test.Issue.Kind, text: String) {
        #expect(kind.description == text)
        #expect(Test::Test.Issue(kind: kind).description == text)
    }

    @Test
    func `an issue describes its place, its severity, whether it is known and its context`() {
        let location = Source.Location.stub(line: 4, column: 2)
        let issue = Test::Test.Issue(
            kind: .unconditional("lost"),
            severity: .warning,
            sourceLocation: location,
            isKnown: true,
            context: "while saving"
        )
        #expect(issue.description == "Unconditional failure: lost at \(location) (warning) (known): while saving")
    }
}
