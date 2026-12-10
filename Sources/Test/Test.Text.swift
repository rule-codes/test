extension Test {

    @frozen public struct Text: Sendable, Hashable {

        public let segments: [Segment]

        public init(_ segments: [Segment]) {
            self.segments = segments
        }

        public init(_ string: String) {
            self.segments = [Segment(string, style: .plain)]
        }
    }
}

extension Test.Text {

    public var plain: String {
        segments.map { $0.content }.joined()
    }

    @available(*, deprecated, renamed: "plain")
    public var plainText: String {
        plain
    }

    public var isEmpty: Bool {
        segments.allSatisfy { $0.content.isEmpty }
    }
}

extension Test.Text: ExpressibleByStringLiteral {

    public init(stringLiteral value: String) {
        self.init(value)
    }
}

extension Test.Text: ExpressibleByStringInterpolation {

    public init(stringInterpolation: DefaultStringInterpolation) {

        self.init(String(stringInterpolation: stringInterpolation))
    }
}

extension Test.Text: ExpressibleByArrayLiteral {

    public init(arrayLiteral elements: Segment...) {
        self.init(elements)
    }
}

extension Test.Text: CustomStringConvertible {

    public var description: String {
        plain
    }
}

extension Test.Text {

    public static func + (lhs: Self, rhs: Self) -> Self {
        Self(lhs.segments + rhs.segments)
    }

    public static func += (lhs: inout Self, rhs: Self) {
        lhs = lhs + rhs
    }
}

#if !hasFeature(Embedded)
    extension Test.Text: Codable {}
#endif
