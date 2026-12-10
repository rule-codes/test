extension Test.Text {

    @frozen public struct Segment: Sendable, Hashable {

        public let content: String

        public let style: Style

        public init(_ content: String, style: Style) {
            self.content = content
            self.style = style
        }
    }
}

extension Test.Text.Segment: CustomStringConvertible {

    public var description: String {
        content
    }
}

extension Test.Text.Segment: ExpressibleByStringLiteral {

    public init(stringLiteral value: String) {
        self.init(value, style: .plain)
    }
}

#if !hasFeature(Embedded)
    extension Test.Text.Segment: Codable {}
#endif

#if !hasFeature(Embedded)
    extension Test.Text.Segment.Style: Codable {}
#endif
