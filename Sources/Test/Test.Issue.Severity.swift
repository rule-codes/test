extension Test.Issue {

    @frozen public enum Severity: Sendable, Hashable, Comparable {

        case warning

        case error
    }
}

#if !hasFeature(Embedded)
    extension Test.Issue.Severity: Codable {}
#endif
