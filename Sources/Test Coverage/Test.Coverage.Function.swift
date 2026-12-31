#if Coverage || Mutation
    public import Path
    public import Test

    extension Test.Coverage {
        public struct Function: Sendable, Hashable {
            public let target: Swift.String
            public let mangled: Swift.String
            public var name: Swift.String
            public let file: Path::Path
            public let line: Swift.Int
            public let column: Swift.Int
            public let count: Swift.Int
            public var exception: Test.Coverage.Exception?

            public init(
                target: Swift.String,
                mangled: Swift.String,
                name: Swift.String? = nil,
                file: Path::Path,
                line: Swift.Int,
                column: Swift.Int = 1,
                count: Swift.Int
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
