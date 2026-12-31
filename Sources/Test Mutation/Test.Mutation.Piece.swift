#if Mutation
    internal import Test

    extension Test.Mutation {
        enum Piece: Sendable, Hashable {
            case text(Swift.String)
            case number
            case source(Swift.Range<Swift.Int>)
        }
    }
#endif
