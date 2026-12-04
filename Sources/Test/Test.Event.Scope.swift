extension Test.Event {

    /// The kinds that start, end or skip one scope of a run: the run itself, a test or a case.
    ///
    /// `Test.Event.Kind.run.started` is the kind `"runStarted"`, as each kind of a scope is its name
    /// followed by `Started`, `Ended` or `Skipped`. Only a test is skipped.
    public struct Scope: Sendable, Hashable {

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
