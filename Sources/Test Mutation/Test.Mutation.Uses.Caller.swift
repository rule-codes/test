#if Mutation
    internal import Test

    extension Test.Mutation.Uses {
        enum Caller: Sendable, Hashable {
            case hash
            case function(Swift.String)
            case other
        }
    }
#endif
