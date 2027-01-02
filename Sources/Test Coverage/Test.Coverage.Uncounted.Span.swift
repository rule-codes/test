#if Coverage || Mutation
    internal import Test
    internal import Text

    extension Test.Coverage.Uncounted {
        struct Span: Sendable {
            let start: Text::Text.Location
            let end: Text::Text.Location
        }
    }

    extension Test.Coverage.Uncounted.Span {
        func contains(_ position: Text::Text.Location) -> Swift.Bool { start <= position && position < end }
    }
#endif
