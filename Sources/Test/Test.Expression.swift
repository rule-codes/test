public import Source
public import Tagged

extension Test {

    @frozen public struct Expression: Sendable, Hashable {

        public let id: ID

        public let code: String

        public let sourceLocation: Source.Location

        public let values: [Value]

        public init(
            id: ID,
            code: String,
            sourceLocation: Source.Location,
            values: [Value] = []
        ) {
            self.id = id
            self.code = code
            self.sourceLocation = sourceLocation
            self.values = values
        }
    }
}

extension Test.Expression {

    public typealias ID = Tagged<Test.Expression, UInt64>
}

extension Test.Expression: CustomStringConvertible {

    public var description: String {
        code
    }
}

#if !hasFeature(Embedded)
    extension Test.Expression: Codable {

        private enum CodingKeys: Swift::String, CodingKey {
            case id
            case code = "sourceCode"
            case sourceLocation
            case values
        }
    }
#endif
