#if Coverage || Mutation
    internal import Cardinal
    internal import Tagged
    internal import Text

    extension Text::Text.Location {
        package init(counting line: Swift.Int, _ column: Swift.Int) {
            self.init(line: .init(Swift.UInt(Swift.max(0, line))), column: .init(Cardinal(Swift.UInt(Swift.max(0, column)))))
        }
    }
#endif
