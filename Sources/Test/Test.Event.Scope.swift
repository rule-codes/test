extension Test.Event {

    @frozen public struct Scope: Sendable, Hashable {

        public let name: Swift::String

        public init(name: Swift::String) {
            self.name = name
        }
    }
}

extension Test.Event.Scope {

    public var started: Test.Event.Kind {
        "\(name)Started"
    }

    public var ended: Test.Event.Kind {
        "\(name)Ended"
    }

    public var skipped: Test.Event.Kind {
        "\(name)Skipped"
    }
}
