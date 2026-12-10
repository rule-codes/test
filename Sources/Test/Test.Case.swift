public import Tagged
extension Test {

    @frozen public struct Case: Sendable, Hashable {

        public let id: ID

        public let arguments: String

        public init(id: ID, arguments: String) {
            self.id = id
            self.arguments = arguments
        }
    }
}

extension Test.Case {

    public typealias ID = Tagged<Test.Case, UInt64>
}

extension Test.Case: CustomStringConvertible {

    public var description: String {
        "Case(\(arguments))"
    }
}

#if !hasFeature(Embedded)
    extension Test.Case: Codable {}
#endif
