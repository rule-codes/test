extension Test.Expression {

    @frozen public struct Value: Hashable {

        public let label: String?

        public let string: String

        public let typeDescription: String

        public let isNil: Bool

        public init(
            label: String? = nil,
            string: String,
            typeDescription: String,
            isNil: Bool = false
        ) {
            self.label = label
            self.string = string
            self.typeDescription = typeDescription
            self.isNil = isNil
        }

        #if !hasFeature(Embedded)
            public init<T>(capturing value: T, label: String? = nil) {
                self.label = label
                self.string = String(describing: value)
                self.typeDescription = String(describing: type(of: value))
                self.isNil = (value as? any Absence)?.isAbsent ?? false
            }
        #endif
    }
}

#if !hasFeature(Embedded)
    private protocol Absence {
        var isAbsent: Bool { get }
    }

    extension Optional: Absence {
        fileprivate var isAbsent: Bool { self == nil }
    }
#endif

extension Test.Expression.Value: CustomStringConvertible {

    public var description: String {
        guard let label else { return string }
        return "\(label) = \(string)"
    }
}

#if !hasFeature(Embedded)
    extension Test.Expression.Value: Codable {

        private enum CodingKeys: Swift::String, CodingKey {
            case label
            case string = "stringValue"
            case typeDescription
            case isNil
        }
    }
#endif
