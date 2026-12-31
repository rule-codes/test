#if Coverage || Mutation
    public import Test

    extension Test.Coverage.Uncounted {
        struct Span: Sendable {
            let start: Test.Coverage.Position
            let end: Test.Coverage.Position
        }
    }

    extension Test.Coverage.Uncounted.Span {
        func contains(_ position: Test.Coverage.Position) -> Swift.Bool { start <= position && position < end }
    }
#endif
