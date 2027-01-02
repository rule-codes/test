#if Coverage || Mutation
    public import Cardinal
    public import Path
    public import Test
    public import Text

    extension Test.Coverage {
        public struct Function: Sendable, Hashable {
            public let target: Swift.String
            public let mangled: Swift.String
            public var name: Swift.String
            public let file: Path::Path
            public let line: Text::Text.Line.Number
            public let column: Text::Text.Line.Column
            public let count: Cardinal
            public var exception: Test.Coverage.Exception?

            public init(
                target: Swift.String,
                mangled: Swift.String,
                name: Swift.String? = nil,
                file: Path::Path,
                line: Text::Text.Line.Number,
                column: Text::Text.Line.Column = 1,
                count: Cardinal
            ) {
                self.target = target
                self.mangled = mangled
                self.name = name ?? mangled
                self.file = file
                self.line = line
                self.column = column
                self.count = count
            }
        }
    }
#endif
