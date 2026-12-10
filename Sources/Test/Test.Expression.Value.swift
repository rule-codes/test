extension Test.Expression {

    @frozen public struct Value: Sendable, Hashable {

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

                let mirror = Mirror(reflecting: value)
                self.isNil = mirror.displayStyle == .optional && mirror.children.isEmpty
            }
        #endif
    }
}

extension Test.Expression.Value: CustomStringConvertible {

    public var description: String {
        guard let label else { return string }
        return "\(label) = \(string)"
    }
}

extension Test.Expression.Value {

    @available(*, deprecated, renamed: "string")
    public var stringValue: String {
        string
    }

    @available(*, deprecated, renamed: "init(label:string:typeDescription:isNil:)")
    public init(
        label: String? = nil,
        stringValue: String,
        typeDescription: String,
        isNil: Bool = false
    ) {
        self.init(label: label, string: stringValue, typeDescription: typeDescription, isNil: isNil)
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
