import Product_Macro
public import Tagged
public import Time

extension Test {

    @Memberwise
    @frozen public struct Event {

        @Default(nil)
        public let id: Test.ID?

        @Default(Identifier.random())
        public let identifier: Identifier

        @Default(nil)
        public let parent: Identifier?

        public let kind: Kind

        @Default(nil)
        public let wall: Time::Time.Instant?

        @Default(nil)
        public let monotonic: Swift::Duration?

        @Default(nil)
        public let elapsed: Duration?

        @Default(nil)
        public let result: Result?

        @Default(nil)
        public let `case`: Test.Case?

        @Default(nil)
        public let reason: Test.Text?

        @Default(nil)
        public let expectation: Test.Expectation?

        @Default(nil)
        public let issue: Test.Issue?

        @Default(nil)
        public let payload: Swift::String?

        @Default(nil)
        public let attachment: Test.Attachment?
    }
}

extension Test.Event {

    public typealias Kind = Tagged<Test.Event, Swift::String>
}

extension Test.Event: CustomStringConvertible {

    public var description: String {
        var parts: [String] = []

        if let id {
            parts.append(id.description)
        }

        if let `case` {
            parts.append("case:\(`case`.id.underlying)")
        }

        parts.append(kind.description)

        if let result {
            parts.append("\(result)")
        }
        if let `case` {
            parts.append(`case`.arguments)
        }
        if let reason {
            parts.append(reason.plain)
        }
        if let expectation {
            parts.append(expectation.isPassing ? "passed" : "failed")
        }
        if let issue {
            parts.append("\(issue.kind)")
        }

        if let payload {
            let truncated =
                payload.count > 64
                ? Swift::String(payload.prefix(64)) + "…"
                : payload
            parts.append("payload:\(truncated)")
        }

        if let monotonic {
            parts.append("monotonic:\(monotonic)")
        }

        if let elapsed {
            parts.append("@\(elapsed)")
        }

        return "Event(\(parts.joined(separator: ", ")))"
    }
}

#if !hasFeature(Embedded)
    extension Test.Event: Codable {}
#endif

extension Test.Event: Swift.Equatable {}
extension Test.Event: Swift.Hashable {}
