#if Mutation
    public import Path
    public import Test

    extension Test.Mutation {
        public struct Changes: Sendable, Hashable {
            public var lines: [Swift.String: Swift.Set<Swift.Int>]
            public var whole: Swift.Set<Swift.String>
        }
    }

    extension Test.Mutation.Changes {
        public init(diff: Swift.String, untracked: [Swift.String] = []) {
            var lines: [Swift.String: Swift.Set<Swift.Int>] = [:]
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
                for number in Swift.Int(first)..<(Swift.Int(first) + Swift.Int(count)) { lines[file, default: []].insert(number) }
            }
            self.init(lines: lines, whole: Swift.Set(untracked))
        }

        public var sources: [Swift.String] { whole.union(lines.keys).filter { $0.hasPrefix("Sources/") && $0.hasSuffix(".swift") }.sorted() }

        public func holds(_ file: Path::Path, _ first: Swift.Int, through last: Swift.Int) -> Swift.Bool {
            if whole.contains(file.description) { return true }
            guard let changed = lines[file.description], first <= last else { return false }
            return (first...last).contains { changed.contains($0) }
        }
    }
#endif
