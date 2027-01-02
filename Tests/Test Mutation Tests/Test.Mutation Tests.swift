#if Mutation
    import Cardinal
    import Tagged
    import Text
    import Source
    import Source_Identity
    import Path
    import Test
    import Test_Mutation
    import Test_Coverage
    import Testing

    @Suite struct `Test.Mutation Tests` {
        static let text = """
            struct Side: Hashable {
                var value: Int
                func hash(into hasher: inout Hasher) {
                    hasher.combine(value)
                    hasher.combine(1)
                }
                func isLong(_ other: Int) -> Bool {
                    guard other > 10 && value == 2 else { return false }
                    log(other)
                    return check(other)
                }
                var half: Int { value / 2 }
                mutating func grow() { step(); if ready() { step() } }
                init?(_ text: String) { guard text.isEmpty else { return nil }; value = 0 }
            }
            """

        static func mutations(_ text: Swift.String) -> [Test::Test.Mutation] { Test::Test.Mutation.Source(text, file: "Side.swift", platform: .init(system: "Linux")).mutations }

        static func lines(_ mutations: [Test::Test.Mutation]) -> [Text::Text.Line.Number] {
            mutations.filter { $0.kind != .body }.map(\.position.line).reduce(into: []) { if $0.last != $1 { $0.append($1) } }
        }

        static func region(_ first: Text::Text.Line.Number, _ last: Text::Text.Line.Number, _ count: Swift.Int) -> Test::Test.Coverage.Region {
            .init(file: "Side.swift", start: .init(line: first, column: 1), end: .init(line: last, column: 200), count: count)
        }

        @Test func `one break per line is chosen, and no call is deleted inside hash(into:)`() {
            let small = Self.mutations(Self.text).filter { $0.kind != .body }
            let chosen = Test::Test.Mutation.chosen(small, in: [Self.region(1, 15, 1)])
            #expect(
                chosen.map { "\($0.position.line) \($0.change)" } == [
                    "8 `other > 10`: > became >=",
                    "9 `log(other)` deleted",
                    "10 `return check(other)` returned false",
                    "12 `value / 2` returned 0",
                    "13 `ready()` negated",
                    "14 `text.isEmpty` negated",
                ]
            )
        }

        @Test func `code that no test ran is not broken`() {
            let small = Self.mutations(Self.text).filter { $0.kind != .body }
            let chosen = Test::Test.Mutation.chosen(small, in: [Self.region(1, 15, 1), Self.region(8, 12, 0)])
            #expect(chosen.map(\.position.line) == [13, 14])
        }

        @Test func `whole bodies return a default or at once`() {
            let bodies = Self.mutations(Self.text).filter { $0.kind == .body }
            #expect(bodies.map(\.position.line) == [7, 12, 13, 14])
            #expect(
                bodies.map(\.change) == [
                    "the whole body returned false", "the whole body returned 0", "the whole body deleted", "the whole body returned nil",
                ]
            )
        }

        @Test func `each break is written behind its number, and the lines stay where they are`() {
            let source = Test::Test.Mutation.Source(Self.text, file: "Side.swift", platform: .init(system: "Linux"))
            let chosen = Test::Test.Mutation.chosen(source.mutations.filter { $0.kind != .body }, in: [Self.region(1, 15, 1)])
            let written = source.written(Swift.Dictionary(uniqueKeysWithValues: chosen.enumerated().map { ($0.offset, $0.element) }))
            let lines = written.split(separator: "\n", omittingEmptySubsequences: false).map { $0.drop { $0 == " " } }
            #expect(lines.count == 15)
            #expect(lines[7] == "guard (__testMutation(0) ? other >= 10 : other > 10) && value == 2 else { return false }")
            #expect(lines[8] == "if !__testMutation(1) { log(other) }")
            #expect(lines[9] == "if __testMutation(2) { return false }; return check(other)")
            #expect(lines[11] == "var half: Int { if __testMutation(3) { return 0 }; return value / 2 }")
            #expect(lines[12] == "mutating func grow() { step(); if __testMutation(4, ready()) { step() } }")
            #expect(source.written([:]) == Self.text)
        }

        @Test func `a break inside the value of another is written in it`() {
            let text = """
                func all(_ values: [Int]) -> [Int] {
                    return values.filter {
                        $0 != 3
                    }
                }
                """
            let source = Test::Test.Mutation.Source(text, file: "Side.swift", platform: .init(system: "Linux"))
            let chosen = Test::Test.Mutation.chosen(source.mutations.filter { $0.kind != .body }, in: [Self.region(1, 5, 1)])
            let written = source.written([4: chosen[0], 5: chosen[1]])
            #expect(
                written == """
                    func all(_ values: [Int]) -> [Int] {
                        if __testMutation(4) { return [] }; return values.filter {
                            (__testMutation(5) ? $0 == 3 : $0 != 3)
                        }
                    }
                    """
            )
        }

        @Test func `the condition of a conditional block and a macro are left alone`() {
            let text = """
                func plain() {
                    #if swift(>=6) && FAST
                        #expect(1 == 2)
                        run()
                        walk()
                    #endif
                }
                """
            #expect(Self.mutations(text).filter { $0.kind != .body }.map(\.change) == ["`run()` deleted", "`walk()` deleted"])
        }

        @Test func `a break that changes nothing, or only the speed, is not made`() {
            let text = """
                extension Side {
                    init?(checked: Int) { log(); guard checked.isEmpty else {
                        return nil }
                        values.reserveCapacity(checked)
                        assert(checked > 3)
                        self.init()
                        Swift::precondition(isRight(checked), "wrong") }
                    var isFree: Bool { false }
                }
                """
            #expect(
                Self.mutations(text).filter { $0.kind != .body }.map(\.change) == [
                    "`log()` deleted", "`checked.isEmpty` negated", "`Swift::precondition(isRight(checked), \"wrong\")` deleted", "`false` returned true",
                ]
            )
        }

        @Test func `an error of the compiler refuses the break that holds its line, or the nearest before it`() {
            let chosen = Test::Test.Mutation.chosen(Self.mutations(Self.text).filter { $0.kind != .body }, in: [Self.region(1, 15, 1)])
            let numbered = Swift.Dictionary(uniqueKeysWithValues: chosen.enumerated().map { ($0.offset, $0.element) })
            let output = """
                /c/Side.swift:9:3: error: call can throw
                /c/Side.swift:11:1: \u{1B}[1;31merror: \u{1B}[1;39mmissing return\u{1B}[0;0m
                /c/Side.swift:13:1: warning: unused
                /c/Other.swift:12:1: error: elsewhere
                /elsewhere/Side.swift:14:1: error: elsewhere
                """
            #expect(Test::Test.Mutation.refused(output, root: "/c", mutations: numbered).named == [1, 2])
        }

        @Test func `only a public or open declaration is marked public`() {
            let text = """
                public struct Box {
                    public func a() { one() }
                    func b() { one() }
                    public private(set) var c: Int { one(); return 1 }
                }
                public extension Box {
                    func d() { one() }
                    private func e() { one() }
                }
                extension Box {
                    func f() { one() }
                    public func g() { func h() { one() } }
                }
                """
            let lines = Self.mutations(text).filter { $0.kind == .call && $0.isPublic }.map(\.position.line)
            #expect(lines == [2, 4, 7, 12])
        }

        @Test func `a break is bound to the code of its declaration, not to its place or its comments`() {
            let first = Self.mutations("func a() {\n    one()\n}\nfunc b() {\n    one()\n}")
            let moved = Self.mutations("\n\nfunc a() {\n    // said\n    one()\n}")
            let changed = Self.mutations("func a() {\n    one()\n    two()\n}")
            #expect(first[0].identity == moved[0].identity)
            #expect(first[0].identity != first[1].identity)
            #expect(first[0].identity != changed[0].identity)
            #expect(Self.mutations("func a() { one(); one() }").map(\.identity).count == Swift.Set(Self.mutations("func a() { one(); one() }").map(\.identity)).count)
        }

        @Test func `the lines of a change are those the diff adds, and every line of a new file`() {
            let diff = """
                diff --git a/Sources/A.swift b/Sources/A.swift
                --- a/Sources/A.swift
                +++ b/Sources/A.swift
                @@ -2 +2 @@ func a() {
                -    old()
                +    new()
                @@ -7,2 +7,0 @@
                @@ -9,0 +8,2 @@
                +++ b/Sources/A B.swift\t
                @@ -1 +1 @@
                """
            let changes = Test::Test.Mutation.Changes(diff: diff, untracked: ["Sources/New.swift"])
            #expect(changes.lines == ["Sources/A.swift": [2, 8, 9], "Sources/A B.swift": [1]])
            #expect(changes.holds("Sources/A.swift", 1, through: 2))
            #expect(!changes.holds("Sources/A.swift", 3, through: 7))
            #expect(changes.holds("Sources/New.swift", 40, through: 40))
            #expect(changes.sources == ["Sources/A B.swift", "Sources/A.swift", "Sources/New.swift"])
            #expect(Test::Test.Mutation.Changes(diff: "+++ b/Tests/A.swift\n@@ -1 +1 @@", untracked: ["Sources/A.md"]).sources.isEmpty)
        }

        @Test func `a deleted file, an unchanged file and an empty stretch hold no change`() {
            let changes = Test::Test.Mutation.Changes(diff: "+++ b/A.swift\n@@ -1 +1,3 @@\n+++ /dev/null\n@@ -1 +7 @@")
            #expect(changes.lines == ["A.swift": [1, 2, 3]])
            #expect(changes.holds("A.swift", 3, through: 3))
            #expect(!changes.holds("B.swift", 1, through: 9))
            #expect(!changes.holds("A.swift", 3, through: 1))
        }

        @Test func `an error that names a declaration and none of its mutations leaves out them all, and those of no other`() {
            let text = "func a() {\n    let x =\n        one\n    if b { c() }\n    d()\n}\nfunc e() {\n    f()\n}"
            let mutations = Test::Test.Mutation.Source(text, file: "Side.swift", platform: .init(system: "Linux")).mutations.filter { $0.kind != .body }
            let numbered = Swift.Dictionary(uniqueKeysWithValues: mutations.enumerated().map { ($0.offset, $0.element) })
            #expect(mutations.map(\.change) == ["`b` negated", "`c()` deleted", "`d()` deleted", "`f()` deleted"])
            func refused(_ line: Swift.Int, _ message: Swift.String) -> Test::Test.Mutation.Refused {
                Test::Test.Mutation.refused("/c/Side.swift:\(line):3: error: \(message)", root: "/c", mutations: numbered)
            }
            #expect(refused(2, "no such type") == ([], [0, 1, 2]))
            #expect(refused(5, "the compiler is unable to type-check this expression in reasonable time; try") == ([], [0, 1, 2]))
            #expect(refused(5, "no such type") == ([2], []))
            #expect(refused(8, "no such type") == ([3], []))
            let both = "/c/Side.swift:2:3: error: no such type\n/c/Side.swift:5:3: error: no such type"
            #expect(Test::Test.Mutation.refused(both, root: "/c", mutations: numbered) == ([2], [0, 1]))
        }

        @Test func `a message without a place refuses nothing`() {
            let chosen = Test::Test.Mutation.chosen(Self.mutations(Self.text).filter { $0.kind != .body }, in: [Self.region(1, 15, 1)])
            let numbered = Swift.Dictionary(uniqueKeysWithValues: chosen.enumerated().map { ($0.offset, $0.element) })
            #expect(Test::Test.Mutation.refused("/c/Side.swift:9: error: odd", root: "/c", mutations: numbered).named == [1])
            for line in ["swift: error: /c/Side.swift:9:3 is odd", "/c/Side.swift: error: odd", "/c/Side.swift:x: error: odd", "/c/Side.swift:1:1: error: before all"] {
                #expect(Test::Test.Mutation.refused(line, root: "/c", mutations: numbered) == ([], []), "\(line)")
            }
        }

        @Test func `a break in a file without a record did not run`() {
            #expect(Test::Test.Mutation.chosen(Self.mutations(Self.text), in: []).isEmpty)
        }

        @Test func `a line number no file has adds no line`() {
            for numbers in ["-5", "9223372036854775807,2", "7,-3", "x", ","] {
                let changes = Test::Test.Mutation.Changes(diff: "+++ b/A.swift\n@@ -1 +\(numbers) @@")
                #expect(changes.lines["A.swift"] ?? [] == (numbers == "7,-3" ? [7] : []), "\(numbers)")
            }
        }

        @Test func `a break of a longer file is not written`() {
            let mutations = Self.mutations(Self.text).enumerated().map { ($0.offset, $0.element) }
            let short = Test::Test.Mutation.Source("let a = 1", file: "Side.swift", platform: .init(system: "Linux"))
            #expect(short.written(Swift.Dictionary(uniqueKeysWithValues: mutations)) == "let a = 1")
        }

        @Test func `what a release build drops, a text for people and a call for speed are not broken`() {
            let text = """
                struct Box: CustomStringConvertible {
                    var description: String { if long { return "a" }; return "b" }
                    func a() {
                        #if DEBUG
                            one()
                        #else
                            two()
                        #endif
                        values.reserve(minimum: n > 0 ? n : 0)
                        values.reserveCapacity(count { $0 > 1 })
                    }
                }
                """
            #expect(Self.mutations(text).filter { $0.kind != .body }.map(\.change) == ["`two()` deleted"])
        }

        @Test func `a value that only feeds reserveCapacity is not broken, and one that is read elsewhere or shared is`() {
            let text = """
                struct Box {
                    static var room: Int { 192 }
                    static var used: Int { 64 }
                    public static var shown: Int { 32 }
                    var size: Int { 16 }
                    func a(_ n: Int) -> String {
                        let extra = n == 3 ? 1 : 2
                        let kept = n == 4 ? 1 : 2
                        text.reserveCapacity(Self.room + Self.used + Self.shown + extra + kept + size)
                        text.append(kept + Self.used)
                        return text
                    }
                }
                """
            #expect(Self.lines(Self.mutations(text)) == [3, 4, 8, 10, 11])
            let other = Test::Test.Mutation.Uses([text, "func b(_ box: Box) { if let size { log(Box.room) } }"])
            #expect(Self.lines(Test::Test.Mutation.Source(text, file: "Side.swift", uses: other).mutations) == [2, 3, 4, 5, 8, 10, 11])
        }

        @Test func `an order is shifted only in a guard or a precondition, and against zero only in a precondition`() {
            let text = """
                func a(_ x: Int, _ y: Int, _ byte: UInt8, _ front: Bool) -> Bool {
                    if x > y { go() }
                    while x < y { go() }
                    guard x > 0, byte < 0x80 else { return false }
                    guard x < y else { return false }
                    precondition(x > 0, front == true ? "a" : "b")
                    fatalError(front == true ? "a" : "b")
                    return x < y
                }
                """
            #expect(Self.mutations(text).filter { $0.kind == .comparison }.map(\.position.line) == [5, 6])
        }

        @Test func `code this platform does not compile is not broken, and code under a condition it cannot decide is`() {
            let text = """
                func a() {
                    #if os(Windows)
                        windows()
                    #elseif canImport(Darwin) || targetEnvironment(simulator)
                        apple()
                    #elseif swift(>=9) && !os(Linux)
                        later()
                    #elseif swift(>=6) || os(macOS)
                        now()
                    #elseif canImport(Musl)
                        musl()
                    #elseif os(Linux) && FAST
                        fast()
                    #elseif !(os(Windows) || false)
                        linux()
                    #elseif FAST
                        never()
                    #else
                        nowhere()
                    #endif
                    #if arch(arm64)
                        arm()
                    #else
                        intel()
                    #endif
                }
                """
            let mutations = Test::Test.Mutation.Source(text, file: "Side.swift", platform: .init(system: "Linux", architecture: "x86_64")).mutations
            #expect(mutations.filter { $0.kind != .body }.map(\.change) == ["now", "fast", "linux", "intel"].map { "`\($0)()` deleted" })
        }

        @Test func `a call in a helper only hash(into:) reaches is not deleted, and one in a helper anything else calls is`() {
            let text = """
                struct Side: Hashable {
                    func hash(into hasher: inout Hasher) { nested(into: &hasher); mixed(into: &hasher); open(into: &hasher) }
                    func nested(into hasher: inout Hasher) { one(); deeper(&hasher) }
                    private func deeper(_ hasher: inout Swift.Hasher) { two(); if more { nested(into: &hasher) } }
                    func mixed(into hasher: inout Hasher) { three() }
                    public func open(into hasher: inout Hasher) { four() }
                    func unused(into hasher: inout Hasher) { five() }
                    func plain() { six() }
                    var digest: Int { var hasher = Hasher(); mixed(into: &hasher); return hasher.finalize() }
                }
                """
            func calls(_ uses: Test::Test.Mutation.Uses) -> [Swift.String] {
                Test::Test.Mutation.Source(text, file: "Side.swift", uses: uses).mutations.filter { $0.kind == .call }.map(\.change)
            }
            let kept = ["three", "four", "five", "six"].map { "`\($0)()` deleted" }
            #expect(calls(.init([text])) == kept + ["`mixed(into: &hasher)` deleted"])
            #expect(!Self.mutations(text).contains { $0.kind == .body && $0.position.line < 5 })
            let tested = calls(.init([text, "@Test func a() { side.nested(into: &hasher) }"]))
            #expect(tested == ["`one()` deleted", "`deeper(&hasher)` deleted", "`two()` deleted", "`nested(into: &hasher)` deleted"] + kept + ["`mixed(into: &hasher)` deleted"])
        }

        @Test func `a value read only for the debugDescription of an error is not broken, and one that is also read elsewhere is`() {
            let text = """
                struct Decoder {
                    var kind: String { value == nil ? "nothing" : "a value" }
                    var place: String { path.isEmpty ? "the top" : "inside" }
                    public var shown: String { "shown" }
                    func fail() -> DecodingError {
                        .dataCorrupted(.init(codingPath: path, debugDescription: "found \\(kind) at \\(place), \\(shown)"))
                    }
                    func isTop() -> Bool { place == "the top" }
                }
                """
            #expect(Self.lines(Self.mutations(text)) == [3, 4, 8])
        }

        @Test func `an estimate of zero is always right, and any other change of an estimate is made`() {
            let text = """
                struct Box: Sequence {
                    var underestimatedCount: Int { values.count }
                    var count: Int { values.count }
                }
                struct Two: Sequence {
                    var underestimatedCount: Int { if a == 1 { return a }; return 0 }
                }
                """
            #expect(
                Self.mutations(text).map { "\($0.position.line) \($0.change)" } == [
                    "3 `values.count` returned 0", "3 the whole body returned 0", "6 `a == 1` negated", "6 `a == 1`: == became !=", "6 `return 0` returned 1",
                ]
            )
        }

        @Test func `a file whose every statement stands behind another platform compiles to nothing`() {
            let linux = Test::Test.Mutation.Platform(system: "Linux")
            for condition in ["os(Windows)", "Glob && os(Windows)", "canImport(WinSDK)", "os(Windows) || os(macOS)", "canImport(SwiftUI)"] {
                #expect(!linux.compiles("// a note\n#if \(condition)\n    import Testing\n#endif\n"), "\(condition)")
            }
            for condition in ["Glob", "os(Linux)", "!os(Windows)", "os(Windows) || Glob"] {
                #expect(linux.compiles("#if \(condition)\n    import Testing\n#endif\n"), "\(condition)")
            }
            #expect(linux.compiles("import Testing\n#if os(Windows)\n    let a = 1\n#endif\n"))
            #expect(linux.compiles("#if os(Windows)\n    let a = 1\n#else\n    let a = 2\n#endif\n"))
            #expect(Test::Test.Mutation.Platform(system: "Windows").compiles("#if os(Windows)\n    let a = 1\n#endif\n"))
        }

        @Test func `a branch for the Objective-C runtime, another byte order or another pointer width is not broken`() {
            for condition in ["_runtime(_ObjC)", "canImport(ObjectiveC)", "_endian(big)", "_pointerBitWidth(_32)"] {
                let text = "func a() {\n    #if \(condition)\n        apple()\n    #else\n        other()\n    #endif\n}"
                #expect(Self.lines(Self.mutations(text)) == [5], "\(condition)")
            }
            #expect(Test::Test.Mutation.Platform(system: "macOS").compiles("#if _runtime(_ObjC)\n    let a = 1\n#endif\n"))
            #expect(!Test::Test.Mutation.Platform(system: "macOS").compiles("#if _runtime(_Native)\n    let a = 1\n#endif\n"))
        }

        static func unrun(_ text: Swift.String, _ stretches: [(first: Text::Text.Line.Number, last: Text::Text.Line.Number)]) -> [Test::Test.Mutation.Unrun] {
            Test::Test.Mutation.Unrun.outermost(stretches.map { region($0.first, $0.last, 0) }, in: ["Side.swift": text])
        }

        @Test func `an unrun stretch has a digest of its declaration and of where it stands, which other code and a comment leave as it is`() {
            func text(_ first: Swift.String, after: Swift.String = "", note: Swift.String = "") -> Swift.String {
                """
                struct Side {
                    func a() -> Int {
                        if x { \(note)
                            return 1
                        }
                        if y {
                            return 1
                        }
                        return \(first)
                    }
                }
                func other() { \(after) }
                """
            }
            let found = Self.unrun(text("2"), [(4, 4), (7, 7)])
            #expect(found.map(\.text) == ["return 1", "return 1"])
            #expect(found.map(\.identity.name) == ["Side.swift Side.a unrun", "Side.swift Side.a unrun"])
            #expect(Swift.Set(found.map(\.identity.digest)).count == 2)
            #expect(Self.unrun(text("2", after: "b()", note: "// why"), [(4, 4), (7, 7)]).map(\.identity) == found.map(\.identity))
            #expect(Self.unrun(text("2"), [(7, 7)]).map(\.identity) == [found[1].identity])
            #expect(Swift.Set(Self.unrun(text("3"), [(4, 4), (7, 7)]).map(\.identity)).isDisjoint(with: found.map(\.identity)))
        }

        @Test func `a private value that only feeds reserveCapacity and otherwise reads only itself is not broken, and one read elsewhere or not private is`() {
            func text(_ modifier: Swift.String, _ more: Swift.String = "") -> Swift.String {
                """
                struct Node {
                    func all() { list.reserveCapacity(leaves) }
                    \(modifier)var leaves: Int { nodes.reduce(0) { $0 + $1.leaves } }
                    \(more)
                }
                """
            }
            #expect(Self.lines(Self.mutations(text("private "))) == [])
            #expect(Self.lines(Self.mutations(text(""))) == [3])
            #expect(Self.lines(Self.mutations(text("private ", "func isBig() -> Bool { leaves == 9 }"))) == [3, 4])
        }

        @Test func `a private value read only for a text that a private function puts in a debugDescription is not broken, and the nearest others are`() {
            func text(_ body: Swift.String, _ modifier: Swift.String = "private ") -> Swift.String {
                """
                extension Decoder {
                    \(modifier)func context(_ text: String, _ path: Path) -> Context { \(body) }
                    private var found: String { value == nil ? "nothing" : "a value" }
                    func fail() -> Failure { .init(context("found \\(found)", path)) }
                }
                """
            }
            let told = ".init(codingPath: path, debugDescription: \"\\(text) here\")"
            #expect(Self.lines(Self.mutations(text(told))) == [])
            #expect(Self.lines(Self.mutations(text(told, ""))) == [3])
            #expect(Self.lines(Self.mutations(text(".init(codingPath: [text], debugDescription: text)"))) == [3])
            #expect(Self.lines(Self.mutations(text(told) + "\nfunc place(_ context: (String, Path) -> Int) {}")) == [3])
            let elsewhere = "struct Other { func isFound() -> Bool { found == \"x\" }; let found: String }"
            #expect(Self.lines(Test::Test.Mutation.Source(text(told), file: "Side.swift", uses: .init([text(told), elsewhere])).mutations) == [])
        }

        @Test func `what only decides whether room is reserved is not broken, and what decides more is`() {
            func text(_ body: Swift.String, _ more: Swift.String = "") -> Swift.String {
                """
                struct Writer {
                    mutating func write(_ count: Int) {
                        \(body)
                    }
                    mutating func reserve(_ count: Int) { if count > bytes.count { bytes.reserveCapacity(count) } }
                    \(more)
                }
                """
            }
            func lines(_ body: Swift.String, _ more: Swift.String = "") -> [Text::Text.Line.Number] { Self.lines(Self.mutations(text(body, more))) }
            #expect(lines("if bytes.isEmpty { bytes.reserveCapacity(count) }") == [])
            #expect(lines("if bytes.isEmpty { bytes.reserveCapacity(count) } else { stop() }") == [3])
            #expect(lines("if bytes.isEmpty { bytes.reserveCapacity(count); step() }") == [3])
            #expect(lines("if bytes.isEmpty {}") == [3])
            #expect(lines("guard bytes.isEmpty else { return }; bytes.reserveCapacity(count)") == [3])
            #expect(lines("writer.reserve(count > 9 ? count : 9)") == [])
            #expect(lines("writer.reserve(table: count)") == [3])
            #expect(lines("writer.reserve(count)", "mutating func reserve(_ seat: Seat) { seats.append(seat) }") == [3, 6])
            #expect(lines("writer.prepare(count)", "mutating func prepare(_ count: Int) { bytes.reserveCapacity(count) }") == [3])
        }

        static func fault(_ inherited: Swift.String, _ more: Swift.String = "") -> Swift.String {
            """
            extension Mail { enum Fault: \(inherited) { case short(String), late(Int) } }
            extension Mail.Fault: TextOutputStreamable {
                func write<Target: TextOutputStream>(to target: inout Target) {
                    target.write("a fault: ")
                    if isLate { target.write("late") }
                }
                func write(to log: Log) { log.write("a fault") }
                func write(_ text: inout String) { text.append("a fault") }
            }
            extension Mail.Fault: CustomStringConvertible {
                var description: String { name + place() }
                private func place() -> String { spell(3 > 2 ? "here" : "there") }
                private var name: String { isLate ? "late" : "short" }
                var isLate: Bool { self == .late(1) }
                \(more)
            }
            """
        }

        @Test func `the text an error writes is not broken, and the same text of another type is`() {
            #expect(Self.lines(Self.mutations(Self.fault("Swift::Error"))) == [7, 8, 14])
            #expect(Self.lines(Self.mutations(Self.fault("Hashable"))) == [4, 5, 7, 8, 12, 13, 14])
        }

        @Test func `what only the text of an error reads is not broken, and what anything else reads is`() {
            #expect(Self.lines(Self.mutations(Self.fault("Error, Hashable", "var code: Int { name == \"late\" ? 1 : 2 }"))) == [7, 8, 13, 14, 15])
            #expect(Self.lines(Self.mutations(Self.fault("Error, Hashable", "func shown() -> String { place() }"))) == [7, 8, 12, 14, 15])
            let text = Self.fault("Error")
            #expect(Self.lines(Self.mutations(text.replacing("private func place", with: "func place"))) == [7, 8, 12, 14])
            let apart = "extension Mail.Fault: Swift.Error {}"
            #expect(Self.lines(Test::Test.Mutation.Source(Self.fault("Hashable"), file: "Side.swift", uses: .init([Self.fault("Hashable"), apart])).mutations) == [7, 8, 14])
            #expect(
                Self.lines(Test::Test.Mutation.Source(Self.fault("Hashable"), file: "Side.swift", uses: .init([Self.fault("Hashable"), "extension Post.Fault: Error {}"])).mutations) == [
                    4, 5, 7, 8, 12, 13, 14,
                ]
            )
        }

        static let ledger = """
            struct Ledger {
                let end: Int
                var marks: Swift::Span<Int> {
                    get {
                        let span = unsafe Swift::Span(_unsafeStart: base, count: end)
                        return unsafe _overrideLifetime(span, borrowing: self)
                    }
                }
                let names: [String]
                let raw: UnsafePointer<Int>
                func isTaken(_ place: Int) -> Bool { marks[place] & 1 == 1 }
                func isRaw(_ place: Int) -> Bool { raw[place] == 1 }
                func isLate(_ place: Int) -> Bool { place > 3 && marks[place] == 1 }
            """

        static func shifts(_ line: Swift.String) -> Swift.Int {
            mutations("\(ledger)\n    func a(_ i: Int) { \(line) }\n}").count { found in
                found.kind == .comparison && found.position.line == 14 && ["end", "limit", "count"].contains { found.change.contains($0) }
            }
        }

        @Test func `a bound in a precondition is not shifted where the next condition reads past the end and traps`() {
            for line in [
                "precondition(i < end && isTaken(i))", "precondition(end > i && !isTaken(i))", "precondition(i < end && isBig && marks[i] > 1)",
                "Swift::precondition((i < end) && isTaken(i))", "precondition(i < names.count && names[i] == name)",
            ] {
                #expect(Self.shifts(line) == 0, "\(line)")
            }
        }

        @Test func `a bound is shifted where the next condition may not trap, reads another place, or is not reached, and where false is an answer`() {
            for line in [
                "precondition(i < end && isRaw(i))", "precondition(i < end && isLate(i))", "precondition(i < end && isTaken(j))",
                "precondition(isTaken(i) && i < end)", "precondition(i < end || isTaken(i))", "precondition(i < limit && isTaken(i))",
                "guard i < end && isTaken(i) else { return }",
            ] {
                #expect(Self.shifts(line) == 1, "\(line)")
            }
            let two = "\(Self.ledger)\n    func a(_ i: Int) { precondition(i < end && isTaken(i)) }\n}\nstruct Other { let end = 2 }"
            #expect(Self.mutations(two).contains { $0.kind == .comparison && $0.position.line == 14 })
        }

        @Test func `the copy does not turn warnings into errors`() {
            #expect(Test::Test.Mutation.Switch.manifest("[.a, .treatAllWarnings(as: .error),]") == "[.a, ]")
            #expect(Test::Test.Mutation.Switch.manifest("[.treatAllWarnings(as: .error)] + [.treatAllWarnings(as: .error), .b]") == "[] + [ .b]")
        }
    }
#endif
