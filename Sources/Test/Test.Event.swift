public import Tagged
public import Time
extension Test {

    @frozen public struct Event {

        public let id: Test.ID?

        public let identifier: Identifier

        public let parent: Identifier?

        public let kind: Kind

        public let wall: Time::Time.Instant?

        public let monotonic: Swift::Duration?

        public let elapsed: Duration?

        public let result: Result?

        public let `case`: Test.Case?

        public let reason: Test.Text?

        public let expectation: Test.Expectation?

        public let issue: Test.Issue?

        public let payload: Swift::String?

        public let attachment: Test.Attachment?

        public init(
            id: Test.ID? = nil,
            identifier: Identifier = .random(),
            parent: Identifier? = nil,
            kind: Kind,
            wall: Time::Time.Instant? = nil,
            monotonic: Swift::Duration? = nil,
            elapsed: Duration? = nil,
            result: Result? = nil,
            case: Test.Case? = nil,
            reason: Test.Text? = nil,
            expectation: Test.Expectation? = nil,
            issue: Test.Issue? = nil,
            payload: Swift::String? = nil,
            attachment: Test.Attachment? = nil
        ) {
            self.id = id
            self.identifier = identifier
            self.parent = parent
            self.kind = kind
            self.wall = wall
            self.monotonic = monotonic
            self.elapsed = elapsed
            self.result = result
            self.`case` = `case`
            self.reason = reason
            self.expectation = expectation
            self.issue = issue
            self.payload = payload
            self.attachment = attachment
        }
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
