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

    @Suite struct `Test.Mutation.Visitor Tests` {
        static func small(_ text: Swift.String) -> [Swift.String] {
            Test::Test.Mutation.Source(text, file: "Side.swift").mutations.filter { $0.kind != .body }.map(\.change)
        }

        @Test func `the condition of every loop, choice and filter is negated, and a truth that is written out is not`() {
            let text = """
                func a() {
                    while true { if b { break } }
                    repeat { c() } while d
                    for e in f where g { h(e) }
                    i(j ? 1 : 2)
                }
                """
            #expect(
                Self.small(text) == ["`b` negated", "`d` negated", "`c()` deleted", "`g` negated", "`h(e)` deleted", "`i(j ? 1 : 2)` deleted", "`j` negated"]
            )
        }

        @Test func `a call is deleted behind try, await and a question mark, and one that ends the program is not`() {
            let text = """
                func a() {
                    try b()
                    try await c()
                    d?.e()
                    h[0]()
                    fatalError("f")
                    Swift.preconditionFailure("g")
                }
                """
            #expect(Self.small(text) == ["`try b()` deleted", "`try await c()` deleted", "`d?.e()` deleted", "`h[0]()` deleted"])
        }

        @Test func `a call that the caller names is left as it is, and a call beside it is deleted`() {
            let text = """
                func a() {
                    CPU.Secret.mark(b.span.bytes)
                    CPU.Secret.release(c.span.bytes)
                    CPU.Secret.wipe(&b)
                    Secret.mark(b)
                    d.mark(b)
                }
                """
            let source = Test::Test.Mutation.Source(text, file: "Side.swift", leaving: ["CPU.Secret.mark", "CPU.Secret.release"])
            #expect(
                source.mutations.filter { $0.kind != .body }.map(\.change) == ["`CPU.Secret.wipe(&b)` deleted", "`Secret.mark(b)` deleted", "`d.mark(b)` deleted"]
            )
            #expect(Self.small(text).count == 5)
        }

        @Test func `a call whose value is the value of a closure, a branch or a property stays`() {
            let text = """
                func a(_ b: Int) -> Side {
                    let c = [b].map { d($0) }
                    let e = if b == 1 { f() } else { g() }
                    return e
                }
                func q(_ b: Int) -> Side {
                    switch b {
                    case 1: h()
                    default: if b == 3 { i() } else { j() }
                    }
                }
                var j: Side { k() }
                func l(_ b: Int) {
                    switch b {
                    case 1: m()
                    default: n()
                    }
                    if b == 2 { o() }
                    do { p() }
                }
                """
            let kept = ["`b == 1`", "`b == 3`"].flatMap { ["\($0) negated", "\($0): == became !="] }
            #expect(Self.small(text) == kept + ["`m()` deleted", "`n()` deleted", "`b == 2` negated", "`b == 2`: == became !=", "`o()` deleted", "`p()` deleted"])
        }

        @Test func `an element of a result builder stays, and a call beside it that is a statement is deleted`() {
            let text = """
                struct Range {
                    @Coder::Coder.Builder<Input, Buffer>
                    var body: some Coding {
                        Coder::Coder.Witness(Input.self, Buffer.self) {
                            IETF.RFC.`9110`.OWS.Coder()
                            Coder::Coder.First.Literal<Input, Buffer>([Byte](utf8: "/"))
                            Repetition(0..., operation: Parameter.Prefixed())
                                .coder(rejected: { log($0); return true }, failure: { _ in .empty })
                            token()
                            if isLong { rest() }
                        }
                        .failure { $0 }
                        spaces()
                    }
                }
                func plain() {
                    work { start(); Swift.print("a"); stop() }
                    list.items().sort()
                }
                """
            let deleted = Self.small(text).filter { $0.hasSuffix(" deleted") }
            #expect(
                deleted == [
                    "`log($0)` deleted", "`work { start(); Swift.print(\"a\"); stop() }` deleted", "`start()` deleted", "`Swift.print(\"a\")` deleted", "`stop()` deleted",
                    "`list.items().sort()` deleted",
                ]
            )
        }

        @Test(arguments: ["try Kit.Make()", "await Make()", "try await Make().padded()", "\"text\"", "name", "Kit.name", "Make<A>()"])
        func `a call beside what only a result builder takes is an element`(element: Swift.String) {
            #expect(Self.small("func a() { work { \(element)\n token() } }").contains("`token()` deleted") == false, "\(element)")
        }

        @Test func `a body with a builder's attribute holds elements, in its choices too, one without it statements, and no call of a script is deleted`() {
            #expect(Self.small("struct A { @Builder var body: some Coding { token(); spaces() } }").isEmpty)
            #expect(Self.small("@Builder func body() -> some Coding { if a { token(); spaces() } }") == ["`a` negated"])
            #expect(Self.small("func body() -> Int { token(); return 1 }").contains("`token()` deleted"))
            #expect(Self.small("start()\nif a { stop() }") == ["`a` negated"])
        }

        @Test func `what an attribute or a macro holds is left alone`() {
            let text = """
                @Flag(a == b) func c() { d() }
                struct Side {
                    #make(e == f)
                    let g = #given(h == i)
                }
                """
            #expect(Self.small(text) == ["`d()` deleted"])
        }

        @Test func `a body that is a choice or a trap is broken as a whole, and each return by itself`() {
            func all(_ text: Swift.String) -> [Swift.String] { Test::Test.Mutation.Source(text, file: "Side.swift").mutations.map(\.change) }
            #expect(all("func a() -> Int { fatalError() }") == ["the whole body returned 0"])
            #expect(
                all("func a() -> Int { if b { return 1 } else { return 2 } }") == [
                    "the whole body returned 0", "`b` negated", "`return 1` returned 0", "`return 2` returned 0",
                ]
            )
            #expect(
                all("func a() -> Int { if b { c { return d } } else { 2 } }").prefix(2) == [
                    "`if b { c { return d } } else { 2 }` returned 0", "the whole body returned 0",
                ]
            )
        }

        @Test func `a change shows at most 80 characters of the code, on one line`() {
            let name = Swift.String(repeating: "a", count: 90)
            #expect(Self.small("func b() {\n    c(\n        d\n    )\n    \(name)()\n}") == ["`c( d )` deleted", "`\(name.prefix(80))…` deleted"])
            let exact = Swift.String(repeating: "a", count: 78)
            #expect(Self.small("func b() { \(exact)() }") == ["`\(exact)()` deleted"])
        }

        @Test func `code at the top of a file is broken without a declaration`() {
            let mutations = Test::Test.Mutation.Source("if a { b() }\nif a { b() }", file: "main.swift").mutations
            #expect(mutations.map(\.change) == ["`a` negated", "`a` negated"])
            #expect(mutations.map(\.identity.name) == ["main.swift condition", "main.swift condition"])
            #expect(mutations.map(\.isPublic) == [false, false])
            #expect(mutations.first?.identity != mutations.last?.identity)
        }

        @Test func `an operator this reader does not know leaves the rest of the file as it is`() {
            #expect(Self.small("func a() { b(c <=> d); e(f == g) }") == ["`b(c <=> d)` deleted", "`e(f == g)` deleted", "`f == g`: == became !="])
        }

        @Test func `code that is not finished yet is read without a stop`() {
            for text in ["func a() { if b == { c() } }", "func a() -> Int { return", "func a() -> Bool { b == }", "func a() { if b == { } }", "var a: Int { get {", "func a() -> Bool { "] {
                let source = Test::Test.Mutation.Source(text, file: "Side.swift")
                #expect(source.written([:]) == text)
                #expect(source.mutations.allSatisfy { $0.position.line == 1 && $0.last == 1 }, "\(text)")
            }
        }

        @Test func `two mutations of the same code are written in each other, always in the same order`() {
            let source = Test::Test.Mutation.Source("func a() { if b == c { d() } }", file: "Side.swift")
            let same = source.mutations.filter { $0.kind == .condition || $0.kind == .comparison }
            #expect(same.map(\.kind) == [.condition, .comparison])
            let written = source.written(Swift.Dictionary(uniqueKeysWithValues: same.enumerated().map { ($0.offset, $0.element) }))
            #expect(written == "func a() { if __testMutation(0, (__testMutation(1) ? b != c : b == c)) { d() } }")
        }

        @Test func `the write of an error that is no text of its own is broken`() {
            let text = "enum Fault: Error { case a }\nextension Fault { func write(to b: inout Text) { b.write(\"a\") } }"
            #expect(Self.small(text) == ["`b.write(\"a\")` deleted"])
            #expect(Self.small(text.replacing(": Error", with: ": Error, TextOutputStreamable")) == [])
        }

        @Test func `a break says on which lines it stands`() {
            let mutations = Test::Test.Mutation.Source("func a() {\n    b(\n        c\n    )\n}", file: "Side.swift").mutations.filter { $0.kind == .call }
            #expect(mutations.map(\.position) == [.init(line: 2, column: 5)])
            #expect(mutations.map(\.last) == [4])
            func isOn(_ line: Swift.Int) -> [Swift.Bool] { mutations.map { $0.isOn(.init(diff: "+++ b/Side.swift\n@@ -1 +\(line) @@")) } }
            #expect(isOn(1) == [false])
            #expect(isOn(3) == [true])
            #expect(isOn(5) == [false])
        }
    }
#endif
