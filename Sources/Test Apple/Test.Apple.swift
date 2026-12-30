#if Text
    internal import Cardinal
    internal import Path
    public import Source
    internal import Tagged
    public import Test
    internal import Text

    public import struct Testing.Issue
    public import struct Testing.SourceLocation

    extension Test {
        public enum Apple {}
    }

    extension Test.Apple {
        public static func source(_ source: Source.Location) -> Testing.SourceLocation? {
            guard let line = Int(exactly: source.line.underlying), let column = Int(exactly: source.column) else { return nil }
            return Self.source(
                fileID: source.file.id,
                filePath: source.file.path?.string ?? source.file.id,
                line: line,
                column: column
            )
        }

        // swift-linter:disable:next raw concept
        // REASON: Swift Testing's own coordinates, handed to Testing.SourceLocation as they come.
        static func source(fileID: String, filePath: String, line: Int, column: Int) -> Testing.SourceLocation? {
            guard fileID.utf8.contains(UInt8(ascii: "/")), line > 0, column > 0 else { return nil }
            return Testing.SourceLocation(fileID: fileID, filePath: filePath, line: line, column: column)
        }
    }

    extension Test.Apple {
        public static func severity(_ severity: Test.Issue.Severity) -> Testing.Issue.Severity {
            switch severity {
            case .warning: .warning
            case .error: .error
            }
        }
    }
#endif
