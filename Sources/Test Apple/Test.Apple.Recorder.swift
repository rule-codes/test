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
                line: Text.Line.Number = #line,
                column: Text.Line.Column = #column
            ) {
                self.init(source: Source.Location(fileID: fileID, filePath: filePath, line: line, column: column))
            }
        }
    }

    extension Test.Apple.Recorder {
        public func record(_ issue: Test.Issue) {
            let place = issue.sourceLocation ?? source
            let known = Test.Apple.source(place)
            let location = known ?? Test.Apple.adapter
            let comment = comment(for: issue, unplaced: known == nil ? place : nil)
            let severity = Test.Apple.severity(issue.severity)
            let record = { _ = Testing.Issue.record(comment, severity: severity, sourceLocation: location) }
            if issue.isKnown {
                Testing.withKnownIssue(comment, sourceLocation: location) { record() }
            } else {
                record()
            }
        }

        public func record(_ attachment: Test.Attachment) {
            Testing.Attachment.record(self.attachment(for: attachment), sourceLocation: Test.Apple.source(source) ?? Test.Apple.adapter)
        }

        func comment(for issue: Test.Issue, unplaced place: Source.Location? = nil) -> Testing.Comment? {
            var text =
                switch issue.kind {
                case .unconditional(let text): text.plain
                default: "\(issue.kind)"
                }
            if let context = issue.context {
                text = text.isEmpty ? context.plain : "\(text): \(context.plain)"
            }
            if let place {
                let site = "at \(place.file.id):\(place.position)"
                text = text.isEmpty ? site : "\(text) \(site)"
            }
            return text.isEmpty ? nil : Testing.Comment(rawValue: text)
        }

        func attachment(for attachment: Test.Attachment) -> Testing.Attachment<[UInt8]> {
            Testing.Attachment(
                attachment.bytes.map { $0.bitPattern },
                named: attachment.name,
                sourceLocation: Test.Apple.source(source) ?? Test.Apple.adapter
            )
        }
    }

    extension Test.Apple {
        public static func record(
            _ message: Swift::String?,
            severity: Test.Issue.Severity,
            fileID: Swift::String,
            // swift-linter:disable:next raw concept
            // REASON: Swift Testing's own coordinates, taken as they come: one that it cannot hold is named in the text, not refused.
            filePath: Swift::String,
            line: Text.Line.Number,
            column: Text.Line.Column
        ) {
            let place = (line: Swift::Int(exactly: line.underlying) ?? 0, column: Swift::Int(exactly: column) ?? 0)
            let known = source(fileID: fileID, filePath: filePath, line: place.line, column: place.column)
            var text = message ?? ""
            if known == nil {
                let site = "at \(fileID):\(place.line):\(place.column)"
                text = text.isEmpty ? site : "\(text) \(site)"
            }
            _ = Testing.Issue.record(
                text.isEmpty ? nil : Testing.Comment(rawValue: text),
                severity: Self.severity(severity),
                sourceLocation: known ?? adapter
            )
        }
    }

    extension Test.Apple.Recorder: Swift.Equatable {}
    extension Test.Apple.Recorder: Swift.Hashable {}
#endif
