import Foundation
import Source
import Tagged
import Test
import Testing

private typealias SUT = Test::Test

extension Test::Test.Expression {
    @Suite struct `Expression Tests` {
        @Suite struct Unit {}
        @Suite struct `Edge Case` {}
    }
}

extension Test::Test.Expression.`Expression Tests`.Unit {
    @Test
    func `init stores all properties`() {
        let loc = Source.Location.stub()
        let expr = SUT.Expression(
            id: 1,
            code: "x == 42",
            sourceLocation: loc,
            values: []
        )
        #expect(expr.id == 1)
        #expect(expr.code == "x == 42")
        #expect(expr.sourceLocation == loc)
        #expect(expr.values.isEmpty)
    }

    @Test
    func `init with values`() {
        let value = SUT.Expression.Value(
            label: "lhs",
            string: "42",
            typeDescription: "Int"
        )
        let expr = SUT.Expression(
            id: 2,
            code: "x == 42",
            sourceLocation: .stub(),
            values: [value]
        )
        #expect(expr.values.count == 1)
        #expect(expr.values[0].label == "lhs")
    }

    @Test
    func `Value init with label`() {
        let value = SUT.Expression.Value(
            label: "result",
            string: "true",
            typeDescription: "Bool"
        )
        #expect(value.label == "result")
        #expect(value.string == "true")
        #expect(value.typeDescription == "Bool")
        #expect(!value.isNil)
    }

    @Test
    func `Value init without label`() {
        let value = SUT.Expression.Value(
            string: "hello",
            typeDescription: "String"
        )
        #expect(value.label == nil)
    }

    @Test
    func `Value capturing init captures description`() {
        let value = SUT.Expression.Value(capturing: 42, label: "x")
        #expect(value.string == "42")
        #expect(value.label == "x")
        #expect(!value.isNil)
    }

    @Test
    func `Value capturing nil marks isNil`() {
        let opt: Int? = nil
        let value = SUT.Expression.Value(capturing: opt)
        #expect(value.isNil)
    }

    @Test
    func `Value capturing non-nil optional marks isNil false`() {
        let opt: Int? = 42
        let value = SUT.Expression.Value(capturing: opt)
        #expect(!value.isNil)
    }
}

extension Test::Test.Expression.`Expression Tests`.`Edge Case` {
    @Test
    func `codable round-trip`() throws {
        let original = SUT.Expression(
            id: 5,
            code: "a > b",
            sourceLocation: .stub(line: 10),
            values: [
                .init(label: "a", string: "3", typeDescription: "Int"),
                .init(label: "b", string: "1", typeDescription: "Int"),
            ]
        )
        let data = try JSONEncoder().encode(original)
        let decoded = try JSONDecoder().decode(SUT.Expression.self, from: data)
        #expect(decoded == original)
    }
}

extension Test::Test.Expression.`Expression Tests`.`Edge Case` {
    @Test
    func `codable keeps the keys sourceCode and stringValue`() throws {
        let expression = SUT.Expression(
            id: 1,
            code: "x == 42",
            sourceLocation: .stub(),
            values: [.init(label: "x", string: "42", typeDescription: "Int")]
        )
        let json = String(decoding: try JSONEncoder().encode(expression), as: UTF8.self)
        #expect(json.contains("\"sourceCode\""))
        #expect(json.contains("\"stringValue\""))
        #expect(try JSONDecoder().decode(SUT.Expression.self, from: Data(json.utf8)) == expression)
    }
}

extension Test::Test.Expression.`Expression Tests`.Unit {
    @Test
    func `an expression describes itself by its code, a value by its label and text`() {
        #expect("\(SUT.Expression(id: 1, code: "x == 42", sourceLocation: .stub()))" == "x == 42")
        #expect("\(SUT.Expression.Value(label: "x", string: "7", typeDescription: "Int"))" == "x = 7")
        #expect("\(SUT.Expression.Value(string: "7", typeDescription: "Int"))" == "7")
    }
}
