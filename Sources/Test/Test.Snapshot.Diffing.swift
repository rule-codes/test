public import Byte
import Sequence

extension Test.Snapshot {

    @frozen public struct Diffing<Format>: Sendable {

        public let serialize: @Sendable (Format) -> [Byte]

        public let parse: @Sendable ([Byte]) -> Format?

        public let diff: @Sendable (Format, Format) -> Diff.Result?

        public init(
            serialize: @escaping @Sendable (Format) -> [Byte],
            parse: @escaping @Sendable ([Byte]) -> Format?,
            diff: @escaping @Sendable (Format, Format) -> Diff.Result?
        ) {
            self.serialize = serialize
            self.parse = parse
            self.diff = diff
        }
    }
}

extension Test.Snapshot.Diffing where Format == [Byte] {

    public static var data: Self {
        Test.Snapshot.Diffing(
            serialize: { $0 },
            parse: { $0 },
            diff: { old, new in
                guard old != new else { return nil }

                let offset =
                    zip(old, new).enumerated().first { $0.element.0 != $0.element.1 }?.offset
                    ?? Swift.min(old.count, new.count)

                let summary =
                    old.count == new.count
                    ? "Binary data differs at offset \(offset) (both \(old.count) bytes)"
                    : "Binary data differs: expected \(old.count) bytes, got \(new.count) bytes (first difference at offset \(offset))"

                return Test.Snapshot.Diff.Result(summary: summary)
            }
        )
    }
}

extension Test.Snapshot.Diffing where Format == String {

    public static var text: Self {
        Test.Snapshot.Diffing(
            serialize: { $0.utf8.map(Byte.init(bitPattern:)) },
            parse: { String(decoding: $0.map { $0.bitPattern }, as: UTF8.self) },
            diff: { old, new in
                guard old != new else { return nil }
                return Test.Snapshot.Diff.Result(summary: "Text content differs")
            }
        )
    }

    public static var lines: Self {
        Test.Snapshot.Diffing(
            serialize: { $0.utf8.map(Byte.init(bitPattern:)) },
            parse: { String(decoding: $0.map { $0.bitPattern }, as: UTF8.self) },
            diff: { old, new in
                guard old != new else { return nil }

                let oldLines = old.split(separator: "\n", omittingEmptySubsequences: false).map(
                    String.init
                )
                let newLines = new.split(separator: "\n", omittingEmptySubsequences: false).map(
                    String.init
                )

                let changes = Sequence.Difference.diff(oldLines, newLines)
                let (removed, added) = changes.counts()

                let summary =
                    if removed == .zero {
                        "\(added) line\(added == .one ? "" : "s") added"
                    } else if added == .zero {
                        "\(removed) line\(removed == .one ? "" : "s") removed"
                    } else {
                        "\(removed) line\(removed == .one ? "" : "s") removed, \(added) line\(added == .one ? "" : "s") added"
                    }

                let styledDiff = Test.Snapshot.Diff.styled(oldLines, newLines)

                return Test.Snapshot.Diff.Result(
                    summary: summary,
                    unified: styledDiff
                )
            }
        )
    }
}
