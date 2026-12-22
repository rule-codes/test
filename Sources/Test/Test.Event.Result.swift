extension Test.Event {

    @frozen public enum Result: Hashable {

        case passed

        case failed

        case skipped
    }
}

#if !hasFeature(Embedded)
    extension Test.Event.Result: Codable {}
#endif
