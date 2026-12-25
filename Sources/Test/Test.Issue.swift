import Product_Macro
public import Source

extension Test {

    @Memberwise
    @frozen public struct Issue: Hashable {

        public let kind: Kind

        @Default(Severity.error)
        public let severity: Severity

        @Default(nil)
        public let sourceLocation: Source.Location?

        @Default(false)
        public let isKnown: Bool

        @Default(nil)
        public let context: Test.Text?
    }
}

extension Test.Issue: CustomStringConvertible {

    public var description: String {
        var result = kind.description

        if let sourceLocation {
            result += " at \(sourceLocation)"
        }

        if severity == .warning {
            result += " (warning)"
        }

        if isKnown {
            result += " (known)"
        }

        if let context {
            result += ": \(context.plain)"
        }

        return result
    }
}

#if !hasFeature(Embedded)
    extension Test.Issue: Codable {}
#endif
