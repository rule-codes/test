public import Tagged
extension Test {

    @frozen public struct Expectation: Hashable {

        public let id: ID

        public let expression: Test.Expression

        public let failure: Failure?

        public init(
            id: ID,
            expression: Test.Expression,
            failure: Failure? = nil
        ) {
            self.id = id
            self.expression = expression
            self.failure = failure
        }
    }
}

extension Test.Expectation {

    public var isPassing: Bool {
        failure == nil
    }

    public var isFailing: Bool {
        !isPassing
    }
}

extension Test.Expectation {

    public typealias ID = Tagged<Test.Expectation, UInt64>
}

extension Test.Expectation: CustomStringConvertible {

    public var description: String {
        guard let failure else { return "✓ \(expression.code)" }
        return "✗ \(expression.code): \(failure.message)"
    }
}

#if !hasFeature(Embedded)
    extension Test.Expectation: Codable {

        private struct Coded: Codable {
            let id: ID
            let expression: Test.Expression
            let isPassing: Bool
            let failure: Failure?
        }

        public init(from decoder: any Decoder) throws {
            let coded = try Coded(from: decoder)
            guard coded.isPassing == (coded.failure == nil) else {
                throw DecodingError.dataCorrupted(
                    DecodingError.Context(
                        codingPath: decoder.codingPath,
                        debugDescription: coded.isPassing
                            ? "Passing expectation must not have a failure"
                            : "Failing expectation must have a failure reason"
                    )
                )
            }
            self.init(id: coded.id, expression: coded.expression, failure: coded.failure)
        }

        public func encode(to encoder: any Encoder) throws {
            try Coded(id: id, expression: expression, isPassing: isPassing, failure: failure).encode(to: encoder)
        }
    }
#endif
