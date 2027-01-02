#if Mutation
    public import Path
    public import Test
    public import Text

    extension Test.Mutation {
        public struct Changes: Sendable, Hashable {
            public var lines: [Swift.String: Swift.Set<Text::Text.Line.Number>]
            public var whole: Swift.Set<Swift.String>
        }
    }

    extension Test.Mutation.Changes {
        public init(diff: Swift.String, untracked: [Swift.String] = []) {
            var lines: [Swift.String: Swift.Set<Text::Text.Line.Number>] = [:]
            var file: Swift.String?
            for line in diff.split(separator: "\n") {
                if line.hasPrefix("+++ ") {
                    file = line.hasPrefix("+++ b/") ? Swift.String(line.dropFirst(6).prefix { $0 != "\t" }) : nil
                    continue
                }
                guard let file, line.hasPrefix("@@ "), let added = line.split(separator: " ").first(where: { $0.hasPrefix("+") }) else { continue }
                let parts = added.dropFirst().split(separator: ",")
                guard let first = parts.first.flatMap({ Swift.UInt32($0) }) else { continue }
                let count = parts.dropFirst().first.flatMap { Swift.UInt32($0) } ?? 1
                for number in Swift.UInt(first)..<(Swift.UInt(first) + Swift.UInt(count)) { lines[file, default: []].insert(.init(number)) }
            }
            self.init(lines: lines, whole: Swift.Set(untracked))
        }

        public var sources: [Swift.String] { whole.union(lines.keys).filter { $0.hasPrefix("Sources/") && $0.hasSuffix(".swift") }.sorted() }

        public func holds(_ file: Path::Path, _ first: Text::Text.Line.Number, through last: Text::Text.Line.Number) -> Swift.Bool {
            if whole.contains(file.description) { return true }
            guard let changed = lines[file.description], first <= last else { return false }
            return changed.contains { first <= $0 && $0 <= last }
        }
    }
#endif
