import Foundation
import Tagged
import Test
import Testing

private typealias SUT = Test::Test

extension Test::Test.Expectation {
    @Suite struct `Expectation Tests` {
        @Suite struct Unit {}
        @Suite struct `Edge Case` {}
    }
}

extension Test::Test.Expectation.`Expectation Tests`.Unit {
    @Test
    func `passing expectation`() {
        let expr = SUT.Expression(
            id: 1,
            code: "x == 42",
            sourceLocation: .stub()
        )
        let expectation = SUT.Expectation(
            id: 1,
            expression: expr
        )
        #expect(expectation.isPassing)
        #expect(!expectation.isFailing)
        #expect(expectation.failure == nil)
    }

    @Test
    func `failing expectation with failure`() {
        let expr = SUT.Expression(
            id: 1,
            code: "x == 42",
            sourceLocation: .stub()
        )
        let failure = SUT.Expectation.Failure(
            message: "Expected 42, got 0"
        )
        let expectation = SUT.Expectation(
            id: 2,
            expression: expr,
            failure: failure
        )
        #expect(!expectation.isPassing)
        #expect(expectation.isFailing)
        #expect(expectation.failure != nil)
    }

    @Test
    func `Failure stores all fields`() {
        let failure = SUT.Expectation.Failure(
            message: "mismatch",
            expected: .init(string: "42", typeDescription: "Int"),
            actual: .init(string: "0", typeDescription: "Int"),
            difference: "expected 42, got 0",
            comment: "check initial value"
        )
        #expect(failure.message.plain == "mismatch")
        #expect(failure.expected?.string == "42")
        #expect(failure.actual?.string == "0")
        #expect(failure.difference != nil)
        #expect(failure.comment != nil)
    }

    @Test
    func `Failure defaults optionals to nil`() {
        let failure = SUT.Expectation.Failure(message: "failed")
        #expect(failure.expected == nil)
        #expect(failure.actual == nil)
        #expect(failure.difference == nil)
        #expect(failure.comment == nil)
    }
}

extension Test::Test.Expectation.`Expectation Tests`.`Edge Case` {
    @Test
    func `codable round-trip for passing`() throws {
        let original = SUT.Expectation(
            id: 1,
            expression: .init(id: 1, code: "true", sourceLocation: .stub())
        )
        let data = try JSONEncoder().encode(original)
        let decoded = try JSONDecoder().decode(SUT.Expectation.self, from: data)
        #expect(decoded == original)
    }

    @Test
    func `codable round-trip for failing with failure`() throws {
        let failure = SUT.Expectation.Failure(
            message: "mismatch",
            expected: .init(string: "42", typeDescription: "Int")
        )
        let original = SUT.Expectation(
            id: 2,
            expression: .init(id: 1, code: "x == 42", sourceLocation: .stub()),
            failure: failure
        )
        let data = try JSONEncoder().encode(original)
        let decoded = try JSONDecoder().decode(SUT.Expectation.self, from: data)
        #expect(decoded == original)
    }
}

extension Test::Test.Expectation.`Expectation Tests`.`Edge Case` {
    static func encoded(isPassing: Bool) throws -> [String: Any] {
        let expectation = SUT.Expectation(
            id: 7,
            expression: SUT.Expression(id: 1, code: "x == 42", sourceLocation: .stub()),
            failure: isPassing ? nil : SUT.Expectation.Failure(message: "Expected 42, got 0")
        )
        return try #require(
            try JSONSerialization.jsonObject(with: try JSONEncoder().encode(expectation)) as? [String: Any]
        )
    }

    @Test(arguments: [true, false])
    func `a consistent expectation survives a JSON round trip`(_ isPassing: Bool) throws {
        let data = try JSONSerialization.data(withJSONObject: try Self.encoded(isPassing: isPassing))
        let decoded = try JSONDecoder().decode(SUT.Expectation.self, from: data)
        #expect(decoded.isPassing == isPassing)
        #expect((decoded.failure == nil) == isPassing)
    }

    @Test
    func `decoding a passing expectation that carries a failure throws`() throws {
        var object = try Self.encoded(isPassing: false)
        object["isPassing"] = true
        let data = try JSONSerialization.data(withJSONObject: object)
        let error = try #require(throws: DecodingError.self) { try JSONDecoder().decode(SUT.Expectation.self, from: data) }
        #expect("\(error)".contains("Passing expectation must not have a failure"))
    }

    @Test
    func `decoding a failing expectation without a failure throws`() throws {
        var object = try Self.encoded(isPassing: true)
        object["isPassing"] = false
        let data = try JSONSerialization.data(withJSONObject: object)
        let error = try #require(throws: DecodingError.self) { try JSONDecoder().decode(SUT.Expectation.self, from: data) }
        #expect("\(error)".contains("Failing expectation must have a failure reason"))
    }
}

extension Test::Test.Expectation.`Expectation Tests`.Unit {
    @Test
    func `an expectation describes its outcome, its code and the reason it failed`() {
        let expression = SUT.Expression(id: 1, code: "x == 42", sourceLocation: .stub())
        let passing = SUT.Expectation(id: 1, expression: expression)
        let failing = SUT.Expectation(id: 2, expression: expression, failure: .init(message: "mismatch"))
        #expect("\(passing)" == "✓ x == 42")
        #expect("\(failing)" == "✗ x == 42: mismatch")
    }

    @Test
    func `a failure describes both values when it has both, and its comment`() {
        let expected = SUT.Expression.Value(string: "42", typeDescription: "Int")
        let actual = SUT.Expression.Value(label: "x", string: "0", typeDescription: "Int")
        #expect("\(SUT.Expectation.Failure(message: "mismatch", expected: expected))" == "mismatch")
        #expect(
            "\(SUT.Expectation.Failure(message: "mismatch", expected: expected, actual: actual, comment: "at start"))"
                == "mismatch (expected: 42, actual: x = 0) — at start"
        )
    }
}
