import Foundation
import Tagged
import Test
import Testing

private typealias SUT = Test::Test

extension Test::Test.Event {
    @Suite struct `Event Tests` {
        @Suite struct Unit {}
        @Suite struct `Edge Case` {}
    }
}

extension Test::Test.Event.`Event Tests`.Unit {
    @Test
    func `init with kind only`() {
        let event = SUT.Event(kind: .run.started)
        #expect(event.id == nil)
        #expect(event.elapsed == nil)
        #expect(event.result == nil)
        #expect(event.`case` == nil)
        #expect(event.reason == nil)
        #expect(event.expectation == nil)
        #expect(event.issue == nil)
    }

    @Test
    func `init with all parameters`() {
        let testID = SUT.ID.stub("myTest")
        let event = SUT.Event(
            id: testID,
            kind: .test.started,
            elapsed: .seconds(1),
            case: SUT.Case(id: 5, arguments: "(x: 5)")
        )
        #expect(event.id == testID)
        #expect(event.`case`?.id == 5)
        #expect(event.elapsed == .seconds(1))
    }

    @Test
    func `Result cases`() {
        #expect(SUT.Event.Result.passed != .failed)
        #expect(SUT.Event.Result.passed != .skipped)
        #expect(SUT.Event.Result.failed != .skipped)
    }

    @Test
    func `runStarted and runEnded kinds`() {
        let start = SUT.Event(kind: .run.started)
        let end = SUT.Event(kind: .run.ended)
        #expect(start.description.contains("run"))
        #expect(end.description.contains("run"))
    }

    @Test
    func `testStarted and testEnded kinds`() {
        let id = SUT.ID.stub("test1")
        let start = SUT.Event(id: id, kind: .test.started)
        let end = SUT.Event(id: id, kind: .test.ended, result: .passed)
        #expect(start.description.count > 0)
        #expect(end.description.count > 0)
        #expect(end.result == .passed)
    }

    @Test
    func `caseStarted and caseEnded kinds`() {
        let testCase = SUT.Case(id: 1, arguments: "(x: 1)")
        let start = SUT.Event(kind: .case.started, case: testCase)
        let end = SUT.Event(kind: .case.ended, case: testCase)
        #expect(start.`case`?.arguments == "(x: 1)")
        #expect(end.`case`?.arguments == "(x: 1)")
    }

    @Test
    func `expectationChecked kind`() {
        let expectation = SUT.Expectation(
            id: 1,
            expression: .init(id: 1, code: "true", sourceLocation: .stub())
        )
        let event = SUT.Event(kind: .expectationChecked, expectation: expectation)
        #expect(event.expectation?.isPassing == true)
    }

    @Test
    func `issueRecorded kind`() {
        let issue = SUT.Issue(kind: .unconditional("fail"))
        let event = SUT.Event(kind: .issueRecorded, issue: issue)
        #expect(event.issue != nil)
    }

    @Test
    func `payload round-trip`() {
        let event = SUT.Event(
            kind: .init(_unchecked: "performanceDiagnostic"),
            payload: "{\"metric\":\"median\"}"
        )
        #expect(event.payload == "{\"metric\":\"median\"}")
        #expect(event.description.contains("payload:"))
    }

    @Test
    func `payload defaults to nil`() {
        let event = SUT.Event(kind: .run.started)
        #expect(event.payload == nil)
    }

    @Test
    func `extensible kind via rawValue`() {
        let custom = SUT.Event.Kind(_unchecked: "metric")
        let event = SUT.Event(kind: custom)
        #expect(event.kind.underlying == "metric")
        #expect(event.kind == custom)
    }

    @Test
    func `Kind equality`() {
        #expect(SUT.Event.Kind.run.started == .run.started)
        #expect(SUT.Event.Kind.run.started != .run.ended)
        #expect(SUT.Event.Kind.test.ended != .test.started)
    }
}

extension Test::Test.Event.`Event Tests`.`Edge Case` {
    @Test
    func `codable round-trip for simple kind`() throws {
        let original = SUT.Event(kind: .run.started)
        let data = try JSONEncoder().encode(original)
        let decoded = try JSONDecoder().decode(SUT.Event.self, from: data)
        #expect(decoded.id == original.id)
        #expect(decoded.`case` == original.`case`)
        #expect(decoded.elapsed == original.elapsed)
        #expect(decoded.kind == original.kind)
    }

    @Test
    func `codable round-trip for event with test ID`() throws {
        let original = SUT.Event(
            id: .stub("t"),
            kind: .test.ended,
            elapsed: .milliseconds(500),
            result: .failed,
            case: SUT.Case(id: 3, arguments: "(x: 3)")
        )
        let data = try JSONEncoder().encode(original)
        let decoded = try JSONDecoder().decode(SUT.Event.self, from: data)
        #expect(decoded.id == original.id)
        #expect(decoded.`case` == original.`case`)
        #expect(decoded.elapsed == original.elapsed)
        #expect(decoded.kind == .test.ended)
        #expect(decoded.result == SUT.Event.Result.failed)
    }

    @Test
    func `Result codable round-trip`() throws {
        for result in [SUT.Event.Result.passed, .failed, .skipped] {
            let data = try JSONEncoder().encode(result)
            let decoded = try JSONDecoder().decode(SUT.Event.Result.self, from: data)
            #expect(decoded == result)
        }
    }

    @Test
    func `codable round-trip for caseStarted kind`() throws {
        let testCase = SUT.Case(id: 1, arguments: "(x: 1)")
        let original = SUT.Event(kind: .case.started, case: testCase)
        let data = try JSONEncoder().encode(original)
        let decoded = try JSONDecoder().decode(SUT.Event.self, from: data)
        #expect(decoded.kind == .case.started)
        #expect(decoded.`case`?.arguments == "(x: 1)")
    }

    @Test
    func `codable round-trip for expectationChecked kind`() throws {
        let expectation = SUT.Expectation(
            id: 1,
            expression: .init(id: 1, code: "x == 42", sourceLocation: .stub())
        )
        let original = SUT.Event(kind: .expectationChecked, expectation: expectation)
        let data = try JSONEncoder().encode(original)
        let decoded = try JSONDecoder().decode(SUT.Event.self, from: data)
        #expect(decoded.kind == .expectationChecked)
        #expect(decoded.expectation?.isPassing == true)
    }

    @Test
    func `codable round-trip for issueRecorded kind`() throws {
        let issue = SUT.Issue(
            kind: .errorCaught(type: "IOError", description: "file not found"),
            sourceLocation: .stub(line: 42),
            isKnown: true
        )
        let original = SUT.Event(kind: .issueRecorded, issue: issue)
        let data = try JSONEncoder().encode(original)
        let decoded = try JSONDecoder().decode(SUT.Event.self, from: data)
        #expect(decoded.kind == .issueRecorded)
        #expect(decoded.issue?.isKnown == true)
    }

    @Test
    func `codable round-trip for event with payload`() throws {
        let original = SUT.Event(
            kind: .init(_unchecked: "performanceDiagnostic"),
            payload: "{\"test\":\"data\"}"
        )
        let data = try JSONEncoder().encode(original)
        let decoded = try JSONDecoder().decode(SUT.Event.self, from: data)
        #expect(decoded.kind.underlying == "performanceDiagnostic")
        #expect(decoded.payload == "{\"test\":\"data\"}")
    }

    @Test
    func `codable round-trip for extensible kind`() throws {
        let original = SUT.Event(kind: .init(_unchecked: "metric"))
        let data = try JSONEncoder().encode(original)
        let decoded = try JSONDecoder().decode(SUT.Event.self, from: data)
        #expect(decoded.kind.underlying == "metric")
    }

    @Test
    func `codable round-trip for testSkipped kind`() throws {
        let original = SUT.Event(kind: .test.skipped, reason: "not ready")
        let data = try JSONEncoder().encode(original)
        let decoded = try JSONDecoder().decode(SUT.Event.self, from: data)
        #expect(decoded.kind == .test.skipped)
        #expect(decoded.reason?.plain == "not ready")
    }

    @Test
    func `Kind codable round-trip`() throws {
        let kinds: [SUT.Event.Kind] = [
            .run.started, .planCreated, .run.ended,
            .test.started, .test.ended, .test.skipped,
            .case.started, .case.ended,
            .expectationChecked, .issueRecorded,
            .init(_unchecked: "custom"),
        ]
        for kind in kinds {
            let data = try JSONEncoder().encode(kind)
            let decoded = try JSONDecoder().decode(SUT.Event.Kind.self, from: data)
            #expect(decoded == kind)
        }
    }
}

extension Test::Test.Event.`Event Tests`.`Edge Case` {
    @Test
    func `scope kinds keep the strings of their kinds`() {
        #expect(SUT.Event.Kind.run.started == "runStarted")
        #expect(SUT.Event.Kind.run.ended == "runEnded")
        #expect(SUT.Event.Kind.test.started == "testStarted")
        #expect(SUT.Event.Kind.test.ended == "testEnded")
        #expect(SUT.Event.Kind.test.skipped == "testSkipped")
        #expect(SUT.Event.Kind.case.started == "caseStarted")
        #expect(SUT.Event.Kind.case.ended == "caseEnded")
    }
}

extension Test::Test.Event.`Event Tests`.Unit {
    @Test
    func `identifier is a lowercase version 4 uuid and parent is kept`() {
        let parent = SUT.Event(kind: .run.started)
        let child = SUT.Event(identifier: .init(high: 0x0123_4567_89AB_4DEF, low: 0x8123_4567_89AB_CDEF), parent: parent.identifier, kind: .test.started)
        #expect(child.identifier.description == "01234567-89ab-4def-8123-456789abcdef")
        #expect(child.parent == parent.identifier)
        #expect(parent.parent == nil)
        #expect(parent.identifier != child.identifier)
        #expect(parent.identifier.description.count == 36)
    }
}

extension Test::Test.Event.`Event Tests`.Unit {
    @Test
    func `an identifier is written as lowercase hexadecimal in five groups`() {
        let identifier = SUT.Event.Identifier(high: 0x0123_4567_89AB_CDEF, low: 0xFEDC_BA98_7654_3210)
        #expect(identifier.description == "01234567-89ab-cdef-fedc-ba9876543210")
    }
}

extension Test::Test.Event.`Event Tests`.Unit {
    @Test
    func `an event describes every part it has, in order`() {
        let event = SUT.Event(
            id: SUT.ID.stub("adds", suite: "Sum"),
            kind: .case.ended,
            monotonic: .seconds(2),
            elapsed: .seconds(1),
            result: .failed,
            case: SUT.Case(id: 5, arguments: "(x: 5)"),
            reason: "a reason",
            expectation: SUT.Expectation(
                id: 1,
                expression: .init(id: 1, code: "x == 42", sourceLocation: .stub()),
                failure: .init(message: "mismatch")
            ),
            issue: SUT.Issue(kind: .knownIssueNotRecorded),
            payload: "data"
        )
        #expect(
            event.description == """
                Event(TestModule.Sum.adds, case:5, caseEnded, failed, (x: 5), a reason, failed, Known issue was not recorded, \
                payload:data, monotonic:2.0 seconds, @1.0 seconds)
                """
        )
    }

    @Test
    func `an event with only a kind describes that kind, and a passing expectation as passed`() {
        #expect(SUT.Event(kind: .run.started).description == "Event(runStarted)")
        let passing = SUT.Expectation(id: 1, expression: .init(id: 1, code: "true", sourceLocation: .stub()))
        #expect(SUT.Event(kind: .expectationChecked, expectation: passing).description == "Event(expectationChecked, passed)")
    }

    @Test(arguments: [(64, false), (65, true)])
    func `a payload is described up to 64 characters`(length: Int, isCut: Bool) {
        let event = SUT.Event(kind: .run.started, payload: String(repeating: "a", count: length))
        #expect(event.description == "Event(runStarted, payload:" + String(repeating: "a", count: 64) + (isCut ? "…)" : ")"))
    }
}
