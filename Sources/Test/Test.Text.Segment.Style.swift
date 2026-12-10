extension Test.Text.Segment {

    @frozen public enum Style: String, Sendable, Hashable, CaseIterable {

        case plain

        case identifier

        case value

        case keyword

        case punctuation

        case emphasis

        case secondary

        case success

        case failure

        case warning

        case diffAdded

        case diffRemoved

        case diffContext
    }
}
