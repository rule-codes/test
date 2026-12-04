extension Test.Expression {

    public struct Value: Sendable, Hashable {

        public let label: String?

        public let stringValue: String

        public let typeDescription: String

        public let isNil: Bool

        public init(
            label: String? = nil,
            stringValue: String,
            typeDescription: String,
            isNil: Bool = false
        ) {
            self.label = label
            self.stringValue = stringValue
            self.typeDescription = typeDescription
            self.isNil = isNil
        }

        #if !hasFeature(Embedded)
            public init<T>(capturing value: T, label: String? = nil) {
                self.label = label
                self.stringValue = String(describing: value)
                self.typeDescription = String(describing: type(of: value))

                let mirror = Mirror(reflecting: value)
                self.isNil = mirror.displayStyle == .optional && mirror.children.isEmpty
            }
        #endif
    }
}

extension Test.Expression.Value: CustomStringConvertible {

    public var description: String {
        guard let label else { return stringValue }
        return "\(label) = \(stringValue)"
    }
}

#if !hasFeature(Embedded)
    extension Test.Expression.Value: Codable {}
#endif
