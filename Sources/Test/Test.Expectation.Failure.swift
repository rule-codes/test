import Product_Macro

extension Test.Expectation {

    @Memberwise
    @frozen public struct Failure: Hashable {

        public let message: Test.Text

        @Default(nil)
        public let expected: Test.Expression.Value?

        @Default(nil)
        public let actual: Test.Expression.Value?

        @Default(nil)
        public let difference: Test.Text?

        @Default(nil)
        public let comment: Test.Text?
    }
}

extension Test.Expectation.Failure: CustomStringConvertible {

    public var description: String {
        var result = message.plain

        if let expected, let actual {
            result += " (expected: \(expected.description), actual: \(actual.description))"
        }

        if let comment {
            result += " — \(comment.plain)"
        }

        return result
    }
}

#if !hasFeature(Embedded)
    extension Test.Expectation.Failure: Codable {}
#endif
