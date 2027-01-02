#if Coverage || Mutation
    public import Path
    internal import Product_Macro
    public import Test

    extension Test.Coverage {
        @Memberwise
        public struct Region: Sendable, Hashable {
            public let file: Path::Path
            public let start: Position
            public let end: Position
            public let count: Swift.Int
        }
    }

    extension Test.Coverage.Region {
        public func holds(_ position: Test.Coverage.Position) -> Swift.Bool { start <= position && position < end }

        public func holds(_ other: Self) -> Swift.Bool {
            file == other.file && start <= other.start && other.end <= end && (start, end) != (other.start, other.end)
        }

        public func text(in source: Swift.String) -> Swift.String {
            let lines = source.split(separator: "\n", omittingEmptySubsequences: false)
            guard start.line >= 1, start.column >= 1, end.column >= 1, end.line <= lines.count, start.line <= end.line else { return "" }
            var held = lines.prefix(end.line).dropFirst(start.line - 1).map(\.utf8)
            if let last = held.popLast() { held.append(last.prefix(end.column - 1)) }
            if let first = held.first { held = [first.dropFirst(start.column - 1)] + held.dropFirst() }
            return held.flatMap { Swift.String(decoding: $0, as: Swift.UTF8.self).split(separator: " ") }.joined(separator: " ")
        }

        static func innermost(at position: Test.Coverage.Position, in regions: [Self]) -> Self? {
            regions.lazy.filter { $0.holds(position) }.max { ($0.start, $1.end) < ($1.start, $0.end) }
        }

        public static func ran(_ position: Test.Coverage.Position, in regions: [Self]) -> Swift.Bool {
            (innermost(at: position, in: regions)?.count ?? 0) > 0
        }

        public static func outermost(_ regions: [Self]) -> [Self] {
            regions.filter { region in !regions.contains { $0.holds(region) } }
        }
    }
#endif
