#if Mutation
    import Cardinal
    import Tagged
    import Text
    import Path
    import Test
    import Test_Mutation
    import Test_Coverage
    import Testing

    @Suite struct `Test.Mutation.Uses Tests` {
        static func lines(_ text: Swift.String) -> [Text::Text.Line.Number] {
            Test::Test.Mutation.Source(text, file: "Side.swift").mutations.filter { $0.kind != .body }.map(\.position.line).reduce(into: []) { if $0.last != $1 { $0.append($1) } }
        }

        static func reader(_ helper: Swift.String, _ call: Swift.String = "tell(found)", _ more: Swift.String = "") -> Swift.String {
            """
            struct Decoder {
                \(helper)
                private var found: String { value == nil ? "nothing" : "a value" }
                func fail() -> Failure { .init(\(call)) }
                \(more)
            }
            """
        }

        @Test func `a private function that only puts its value in a debugDescription is seen through, with or without a label`() {
            #expect(Self.lines(Self.reader("private func tell(_ text: String) -> Context { .init(debugDescription: text) }")) == [])
            #expect(Self.lines(Self.reader("private func tell(text: String) -> Context { .init(debugDescription: text) }", "tell(text: found)")) == [])
        }

        @Test(arguments: [
            "private func tell(_ text: String = \"\") -> Context { .init(debugDescription: text) }",
            "private func tell(_ text: String...) -> Context { .init(debugDescription: text) }",
            "private func tell(_ text: String) -> Context",
            "private let tell = { (text: String) in Context(debugDescription: text) }",
            "private func tell(_ text: String) -> Context { log(text); return .init(debugDescription: text) }",
        ])
        func `a function with a default, a list, no body or another use of its value is not seen through`(helper: Swift.String) {
            #expect(Self.lines(Self.reader(helper)).contains(3))
        }

        @Test(arguments: [
            "let tell = { text in Context(text) }", "let tell: (String) -> Context", "func a(tell: (String) -> Context) {}", "func a(_ tell: (String) -> Context) {}",
            "func a(tell: (String) -> Context, _ b: (String) -> Context) {}", "func tell(_ side: Side) {}",
        ])
        func `a function whose name another declaration has too is not seen through`(more: Swift.String) {
            let helper = "private func tell(_ text: String) -> Context { .init(debugDescription: text) }"
            #expect(Self.lines(Self.reader(helper, "tell(found)", more)).contains(3))
        }

        @Test func `a call with another number of values or a closure behind it is not seen through`() {
            let helper = "private func tell(_ text: String) -> Context { .init(debugDescription: text) }"
            #expect(Self.lines(Self.reader(helper, "tell(found, 1)")) == [3])
            #expect(Self.lines(Self.reader(helper, "tell(found) { 1 }")) == [3])
        }

        @Test func `a private function that is also called for something else, or a base that is also reserved, is broken`() {
            func helper(_ more: Swift.String) -> Swift.String {
                """
                struct Decoder {
                    private func tell(_ text: String) -> Context { if a { b() }; return .init(debugDescription: text) }
                    func c() -> Failure { .init(debugDescription: tell("c")) }
                    \(more)
                }
                """
            }
            #expect(Self.lines(helper("")) == [])
            #expect(Self.lines(helper("func d() -> Side { e(tell(\"d\")) }")) == [2])
            func reserved(_ more: Swift.String) -> Swift.String {
                "struct Writer {\n    private var bytes: [Int] { a ? b : c }\n    func d() { e.reserveCapacity(bytes.count)\(more) }\n}"
            }
            #expect(Self.lines(reserved("")) == [])
            #expect(Self.lines(reserved("; bytes.reserveCapacity(1)")) == [2])
        }

        @Test func `what is read after a value that only a debugDescription shows is broken`() {
            let helper = "private func tell(_ text: String) -> Context { .init(debugDescription: text) }"
            let late = "private var late: String { a == b ? \"c\" : \"d\" }"
            #expect(Self.lines(Self.reader(helper, "tell(found), late", late)) == [5])
        }

        @Test func `a private function that calls itself is still only read for a debugDescription`() {
            let text = "struct Side {\n    private func tell(_ n: Int) -> String { n == 0 ? \"\" : tell(n) }\n    func a() -> Failure { .init(debugDescription: tell(1)) }\n}"
            #expect(Self.lines(text) == [])
            #expect(Self.lines(text.replacing("private ", with: "")) == [2])
        }

        @Test func `a call from a function inside hash(into:) is hashed, and a name another file shares is not`() {
            let text = """
                struct Side: Hashable {
                    func hash(into hasher: inout Hasher) { func a() { b(&hasher) }; a() }
                    func b(_ hasher: inout Hasher) { one() }
                }
                """
            func lines(_ beside: Swift.String) -> [Text::Text.Line.Number] {
                Test::Test.Mutation.Source(text, file: "Side.swift", uses: .init([text, beside])).mutations.filter { $0.kind == .call }.map(\.position.line)
            }
            #expect(!lines("").contains(3))
            #expect(lines("struct Other { public func b(_ hasher: inout Hasher) {} }").contains(3))
        }

        @Test func `several values bound at once are never set aside`() {
            let text = """
                func a() {
                    let (b, c) = (d == 1, 2)
                    let e = f == 1 ? 1 : 2, g = 3
                    h.reserveCapacity(b + c + e + g)
                }
                """
            #expect(Self.lines(text) == [2, 3])
            #expect(Self.lines("struct Side {\n    private let (b, c) = (d == 1, 2)\n}") == [2])
        }

        @Test func `a name that a closure or a function gives its value too says nothing about the end of an array`() {
            func isShifted(_ more: Swift.String) -> Swift.Bool {
                let text = "struct Side {\n    let names: [Int]\n    func a(_ i: Int) { precondition(i < names.count && names[i] == b) }\n    \(more)\n}"
                return Test::Test.Mutation.Source(text, file: "Side.swift").mutations.contains { $0.change.hasPrefix("`i < names.count`") }
            }
            #expect(!isShifted(""))
            #expect(!isShifted("let c = { (other: Int) in other }"))
            for more in [
                "let c = { (names: Int) in names }", "let c = { (_ names: Int) in names }", "let c = { names in names }", "func c(names: Int) {}", "func c(_ names: Int) {}",
            ] {
                #expect(isShifted(more), "\(more)")
            }
        }

        @Test func `a helper that takes a hasher and is reached through another one twice is still only hashed`() {
            let text = """
                struct Side: Hashable {
                    func hash(into hasher: inout Hasher) { a(&hasher); b(&hasher) }
                    func a(_ hasher: inout Hasher) { one(); c(&hasher) }
                    func b(_ hasher: inout Hasher) { two(); c(&hasher) }
                    func c(_ hasher: inout Swift::Hasher) { three() }
                }
                """
            #expect(Self.lines(text) == [])
        }
    }
#endif
