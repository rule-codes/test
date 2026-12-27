#if Text
    internal import Test
    internal import Testing

    extension Test::Test.Apple {
        static var adapter: Testing.SourceLocation { #_sourceLocation }
    }
#endif
