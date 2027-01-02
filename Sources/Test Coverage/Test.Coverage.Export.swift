#if Coverage || Mutation
    internal import Cardinal
    public import JSON
    public import Path
    public import Test
    internal import Text

    extension Test.Coverage {
        public struct Export: Sendable {
            public let documents: [JSON]

            public init(_ json: JSON) {
                self.documents = [json]
            }

            public init(_ documents: [JSON]) {
                self.documents = documents
            }
        }
    }

    extension Test.Coverage.Export {
        public typealias Library = (target: Swift.String, directory: Swift.String)

        static func place(of text: Swift.String, root: Swift.String, libraries: [Library]) -> (target: Swift.String, file: Path::Path)? {
            for library in libraries {
                let prefix = library.directory.hasSuffix("/") ? library.directory : library.directory + "/"
                guard text.hasPrefix(prefix) else { continue }
                let rootPrefix = root.hasSuffix("/") ? root : root + "/"
                return file(at: text.hasPrefix(rootPrefix) ? Swift.String(text.dropFirst(rootPrefix.count)) : text).map { (library.target, $0) }
            }
            return nil
        }

        private static func file(at text: Swift.String) -> Path::Path? {
            guard text.split(separator: "/", omittingEmptySubsequences: false).allSatisfy({ !["", ".", ".."].contains($0) }) else { return nil }
            return Path::Path(checking: text)
        }

        static func mangled(_ function: JSON) -> Swift.String {
            let written = Swift.String(function["name"])
            guard let mark = written.firstRange(of: "$s") else { return written }
            return Swift.String(written[mark.lowerBound...])
        }

        public func functions(root: Swift.String, libraries: [Library]) -> [Test.Coverage.Function] {
            var found: [Swift.String: Test.Coverage.Function] = [:]
            for data in documents.flatMap({ Self.items($0["data"]) }) {
                for function in Self.items(data["functions"]) {
                    guard let file = Self.items(function["filenames"]).first.map({ Swift.String($0) }),
                        let place = Self.place(of: file, root: root, libraries: libraries)
                    else { continue }
                    let mangled = Self.mangled(function)
                    let start = Self.items(Self.items(function["regions"]).first ?? .null).map(Self.integer)
                    let begun = Text::Text.Location(counting: start.first ?? 0, start.dropFirst().first ?? 0)
                    let count = Cardinal(Swift.UInt(Swift.max(0, Self.integer(function["count"]))))
                    if let earlier = found[mangled], earlier.count >= count { continue }
                    found[mangled] = .init(target: place.target, mangled: mangled, file: place.file, line: begun.line, column: begun.column, count: count)
                }
            }
            let destroying = Swift.Set(found.keys.filter { $0.hasSuffix("fd") })
            found = found.filter { !($0.key.hasSuffix("fD") && destroying.contains($0.key.dropLast() + "d")) }
            return found.values.sorted { ($0.file.string, $0.line, $0.mangled) < ($1.file.string, $1.line, $1.mangled) }
        }

        public func regions(
            root: Swift.String,
            libraries: [Library],
            excepting: Swift.Set<Swift.String> = [],
            uncounted: [Swift.String: Test.Coverage.Uncounted] = [:],
            judging: (Path::Path) -> Swift.Bool = { _ in true }
        ) -> [Test.Coverage.Region] {
            var counts: [Test.Coverage.Region: Swift.Int] = [:]
            for data in documents.flatMap({ Self.items($0["data"]) }) {
                for function in Self.items(data["functions"]) {
                    guard !excepting.contains(Self.mangled(function)) else { continue }
                    let files = Self.items(function["filenames"]).map { Self.place(of: Swift.String($0), root: root, libraries: libraries)?.file }
                    var own: [Path::Path: [Test.Coverage.Region]] = [:]
                    for region in Self.items(function["regions"]) {
                        let values = Self.items(region).map(Self.integer)
                        guard values.count >= 8, values[7] == 0 else { continue }
                        let place = values[5]
                        guard place >= 0, place < files.count, let file = files[place], judging(file) else { continue }
                        own[file, default: []].append(
                            .init(
                                file: file,
                                start: .init(counting: values[0], values[1]),
                                end: .init(counting: values[2], values[3]),
                                count: values[4]
                            )
                        )
                    }
                    for (file, read) in own {
                        for region in uncounted[file.description]?.counted(read) ?? read {
                            let place = Test.Coverage.Region(file: file, start: region.start, end: region.end, count: 0)
                            counts[place] = Swift.max(counts[place] ?? 0, region.count)
                        }
                    }
                }
            }
            return counts.map { .init(file: $0.key.file, start: $0.key.start, end: $0.key.end, count: $0.value) }
                .sorted { ($0.file.string, $0.start, $1.end) < ($1.file.string, $1.start, $0.end) }
        }

        public func lines(
            root: Swift.String,
            libraries: [Library],
            excepting: Swift.Set<Swift.String> = [],
            uncounted: [Swift.String: Test.Coverage.Uncounted] = [:],
            judging: (Path::Path) -> Swift.Bool = { _ in true }
        ) -> [Swift.String: (count: Swift.Int, covered: Swift.Int)] {
            let packs = uncounted.filter { !$0.value.loops.isEmpty }
            let regions = packs.isEmpty ? [:] : Swift.Dictionary(grouping: regions(root: root, libraries: libraries, uncounted: packs, judging: judging), by: \.file)
            var files: [Path::Path: File] = [:]
            for data in documents.flatMap({ Self.items($0["data"]) }) {
                for file in Self.items(data["files"]) {
                    guard let place = Self.place(of: Swift.String(file["filename"]), root: root, libraries: libraries),
                        judging(place.file)
                    else { continue }
                    let segments = Self.items(file["segments"])
                    let missed =
                        packs[place.file.description].map { pack in
                            Self.executed(segments) { position, count in
                                guard count == 0, pack.loop(of: position) != nil else { return count }
                                return Test.Coverage.Region.innermost(at: position, in: regions[place.file] ?? [])?.count ?? 0
                            }
                            .subtracting(Self.executed(segments))
                        } ?? []
                    let summary = file["summary"]["lines"]
                    let read = File(
                        target: place.target,
                        count: Self.number(of: summary["count"]),
                        covered: Self.number(of: summary["covered"]) &+ missed.count,
                        executed: documents.count > 1 ? Self.executed(segments).union(missed) : []
                    )
                    files[place.file] = files[place.file].map { $0.merged(read) } ?? read
                }
            }
            let excepted = excepting.isEmpty ? [:] : spanned(only: excepting, root: root, libraries: libraries)
            var lines: [Swift.String: (count: Swift.Int, covered: Swift.Int)] = [:]
            for (path, file) in files {
                var total = lines[file.target] ?? (0, 0)
                total.count &+= Swift.max(file.covered, file.count &- (excepted[path]?.count ?? 0))
                total.covered &+= file.covered
                lines[file.target] = total
            }
            return lines
        }

        private func spanned(only names: Swift.Set<Swift.String>, root: Swift.String, libraries: [Library]) -> [Path::Path: Swift.Set<Swift.Int>] {
            var named: [Path::Path: Swift.Set<Swift.Int>] = [:]
            var others: [Path::Path: Swift.Set<Swift.Int>] = [:]
            for data in documents.flatMap({ Self.items($0["data"]) }) {
                for function in Self.items(data["functions"]) {
                    guard let file = Self.items(function["filenames"]).first.map({ Swift.String($0) }),
                        let place = Self.place(of: file, root: root, libraries: libraries)
                    else { continue }
                    let body = Self.items(Self.items(function["regions"]).first ?? .null).map(Self.integer)
                    guard body.count >= 3, body[0] <= body[2] else { continue }
                    if names.contains(Self.mangled(function)) {
                        named[place.file, default: []].formUnion(body[0]...body[2])
                    } else {
                        others[place.file, default: []].formUnion(body[0]...body[2])
                    }
                }
            }
            return Swift.Dictionary(uniqueKeysWithValues: named.map { ($0.key, $0.value.subtracting(others[$0.key] ?? [])) })
        }

        private static func items(_ json: JSON) -> [JSON] { json.array ?? [] }

        private static func integer(_ json: JSON) -> Swift.Int { Swift.Int(json) ?? 0 }

        private static func holds(_ json: JSON) -> Swift.Bool { Swift.Bool(json) == true }

        private static func number(of lines: JSON) -> Swift.Int { Swift.Int(lines).flatMap(Swift.UInt32.init(exactly:)).map(Swift.Int.init) ?? 0 }

        static func executed(
            _ segments: [JSON],
            counting: (Text::Text.Location, Swift.Int) -> Swift.Int = { $1 }
        ) -> Swift.Set<Swift.Int> {
            typealias Segment = (line: Swift.Int, count: Swift.Int, counted: Swift.Bool, entry: Swift.Bool, gap: Swift.Bool)
            let read: [Segment] = segments.compactMap { segment in
                let values = items(segment)
                guard values.count >= 6 else { return nil }
                let place = Text::Text.Location(counting: integer(values[0]), integer(values[1]))
                return (integer(values[0]), counting(place, integer(values[2])), holds(values[3]), holds(values[4]), holds(values[5]))
            }
            guard let first = read.first?.line, let last = read.last?.line, first <= last else { return [] }
            var lines: Swift.Set<Swift.Int> = []
            var wrapped = 0
            var rest = read[...]
            for line in first...last {
                let own = rest.prefix { $0.line == line }
                rest = rest.dropFirst(own.count)
                let starts = own.filter { $0.entry && $0.counted && !$0.gap }
                let isSkipped = own.first.map { !$0.counted && $0.entry } == true
                if !isSkipped, wrapped > 0 || starts.contains(where: { $0.count > 0 }) { lines.insert(line) }
                if let end = own.last { wrapped = end.counted ? end.count : 0 }
            }
            return lines
        }

        public static func demangled(_ output: Swift.String) -> [Swift.String: Swift.String] {
            var names: [Swift.String: Swift.String] = [:]
            for line in output.split(separator: "\n") {
                guard let arrow = line.firstRange(of: " ---> ") else { continue }
                names[Swift.String(line[..<arrow.lowerBound])] = Swift.String(line[arrow.upperBound...])
            }
            return names
        }
    }

    extension Test.Coverage.Export: Swift.Equatable {}
    extension Test.Coverage.Export: Swift.Hashable {}
#endif
