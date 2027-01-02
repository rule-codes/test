#if Coverage || Mutation
    internal import Cardinal
    public import Path
    internal import Tagged
    public import Text
    internal import Product_Macro
    public import Test

    extension Test.Coverage {
        @Memberwise
        public struct Region: Sendable, Hashable {
            public let file: Path::Path
            public let start: Text::Text.Location
            public let end: Text::Text.Location
            public let count: Swift.Int
        }
    }

    extension Test.Coverage.Region {
        public func holds(_ position: Text::Text.Location) -> Swift.Bool { start <= position && position < end }

        public func holds(_ other: Self) -> Swift.Bool {
            file == other.file && start <= other.start && other.end <= end && (start, end) != (other.start, other.end)
        }

        public func text(in source: Swift.String) -> Swift.String {
            let lines = source.split(separator: "\n", omittingEmptySubsequences: false)
            let (first, last) = (Swift.Int(clamping: start.line.underlying), Swift.Int(clamping: end.line.underlying))
            let (opening, closing) = (Swift.Int(bitPattern: start.column), Swift.Int(bitPattern: end.column))
            guard first >= 1, opening >= 1, closing >= 1, last <= lines.count, first <= last else { return "" }
            var held = lines.prefix(last).dropFirst(first - 1).map(\.utf8)
            if let tail = held.popLast() { held.append(tail.prefix(closing - 1)) }
            if let head = held.first { held = [head.dropFirst(opening - 1)] + held.dropFirst() }
            return held.flatMap { Swift.String(decoding: $0, as: Swift.UTF8.self).split(separator: " ") }.joined(separator: " ")
        }

        static func innermost(at position: Text::Text.Location, in regions: [Self]) -> Self? {
            regions.lazy.filter { $0.holds(position) }.max { ($0.start, $1.end) < ($1.start, $0.end) }
        }

        public static func ran(_ position: Text::Text.Location, in regions: [Self]) -> Swift.Bool {
            (innermost(at: position, in: regions)?.count ?? 0) > 0
        }

        public static func outermost(_ regions: [Self]) -> [Self] {
            regions.filter { region in !regions.contains { $0.holds(region) } }
        }
    }
#endif
