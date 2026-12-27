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
            guard source.file.id.utf8.contains(UInt8(ascii: "/")),
                let line = Int(exactly: source.line.underlying), line > 0,
                let column = Int(exactly: source.column), column > 0
            else { return nil }
            return Testing.SourceLocation(
                fileID: source.file.id,
                filePath: source.file.path?.string ?? source.file.id,
                line: line,
                column: column
            )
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
