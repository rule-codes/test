#if Text
    internal import Byte
    public import Path
    public import Source
    public import Test
    internal import struct Testing.Attachment
    internal import struct Testing.Comment
    internal import struct Testing.Issue
    internal import struct Testing.SourceLocation
    internal import func Testing.withKnownIssue

    extension Test.Apple {
        @frozen public struct Recorder {
            public let source: Source.Location

            public init(source: Source.Location) {
                self.source = source
            }

            public init(
                fileID: Swift::String = #fileID,
                filePath: Path = #filePath,
                line: Int = #line,
                column: Int = #column
            ) {
                self.init(source: Source.Location(fileID: fileID, filePath: filePath, line: Text.Line.Number(UInt(line)), column: Text.Line.Column(_unchecked: Cardinal(UInt(column)))))
            }
        }
    }

    extension Test.Apple.Recorder {
        public func record(_ issue: Test.Issue) {
            let comment = comment(for: issue)
            let location = Test.Apple.source(issue.sourceLocation ?? source)
            let severity = Test.Apple.severity(issue.severity)
            if issue.isKnown {
                Testing.withKnownIssue(comment, sourceLocation: location) {
                    Testing.Issue.record(comment, severity: severity, sourceLocation: location)
                }
            } else {
                Testing.Issue.record(comment, severity: severity, sourceLocation: location)
            }
        }

        public func record(_ attachment: Test.Attachment) {
            Testing.Attachment.record(self.attachment(for: attachment), sourceLocation: Test.Apple.source(source))
        }

        func comment(for issue: Test.Issue) -> Testing.Comment? {
            let headline: Swift::String
            switch issue.kind {
            case .unconditional(let text): headline = text.plain
            default: headline = "\(issue.kind)"
            }
            guard let context = issue.context else {
                return headline.isEmpty ? nil : Testing.Comment(rawValue: headline)
            }
            return Testing.Comment(rawValue: headline.isEmpty ? context.plain : "\(headline): \(context.plain)")
        }

        func attachment(for attachment: Test.Attachment) -> Testing.Attachment<[UInt8]> {
            Testing.Attachment(
                attachment.bytes.map { $0.bitPattern },
                named: attachment.name,
                sourceLocation: Test.Apple.source(source)
            )
        }
    }

    extension Test.Apple.Recorder: Swift.Equatable {}
    extension Test.Apple.Recorder: Swift.Hashable {}
#endif
