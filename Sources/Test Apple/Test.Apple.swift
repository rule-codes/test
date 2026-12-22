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
        @frozen public enum Apple {}
    }

    extension Test.Apple {
        public static func source(_ source: Source.Location) -> Testing.SourceLocation {
            .init(
                fileID: source.file.id,
                filePath: source.file.path?.string ?? source.file.id,
                line: Int(source.line.underlying),
                column: Int(clamping: source.column)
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
