#if Mutation
    import Path
    import Test
    import Test_Mutation
    import Testing

    @Suite struct `Test.Mutation.Owner Tests` {
        static func changes(_ text: Swift.String, _ kinds: Swift.Set<Test::Test.Mutation.Kind> = [.call, .result, .body]) -> [Swift.String] {
            Test::Test.Mutation.Source(text, file: "Side.swift").mutations.filter { kinds.contains($0.kind) }.map(\.change)
        }

        @Test(arguments: [
            ("Int?", "nil"), ("Swift.Optional<Int>", "nil"), ("[Int]", "[]"), ("Array<Int>", "[]"), ("Swift::Set<Int>", "[]"), ("ArraySlice<Int>", "[]"),
            ("ContiguousArray<Int>", "[]"), ("[Int: Int]", "[:]"), ("Dictionary<Int, Int>", "[:]"), ("Bool", "false"), ("Swift::UInt8", "0"),
            ("Double", "0"), ("String", "\"\""), ("Swift.Substring", "\"\""),
        ])
        func `a type of the standard library has a plain default`(type: Swift.String, fallback: Swift.String) {
            #expect(Self.changes("func a() -> \(type) { return b }") == ["the whole body returned \(fallback)", "`return b` returned \(fallback)"])
        }

        @Test(arguments: ["Side", "(Int, Int)", "some View", "Swift.Mutex<Int>"])
        func `a value of any other type has no default, so it is not broken`(type: Swift.String) {
            #expect(Self.changes("func a() -> \(type) { return b }").isEmpty)
        }

        @Test func `a default that the code gives already is another one for a number and a truth, and no break for the rest`() {
            #expect(Self.changes("func a() -> Int { 0 }") == ["`0` returned 1", "the whole body returned 1"])
            #expect(Self.changes("func a() -> Bool { false }") == ["`false` returned true", "the whole body returned true"])
            #expect(Self.changes("func a() -> Bool { true }") == ["`true` returned false", "the whole body returned false"])
            for (type, value) in [("Int?", "nil"), ("[Int]", "[]"), ("[Int: Int]", "[:]"), ("String", "\"\"")] {
                #expect(Self.changes("func a() -> \(type) { \(value) }").isEmpty, "\(type)")
            }
        }

        @Test(arguments: ["", " -> Void", " -> ()", " -> Swift.Void"])
        func `a function that gives nothing returns at once`(result: Swift.String) {
            #expect(Self.changes("func a()\(result) { b(); c() }") == ["the whole body deleted", "`b()` deleted", "`c()` deleted"])
        }

        @Test func `what a result builder builds is left alone`() {
            let text = """
                struct Side {
                    @Builder func a() -> [Int] { b(); c() }
                    @Kit.Builder var d: [Int] { b(); c() }
                    @Builder subscript(_ e: Int) -> [Int] { b(); c() }
                    @inlinable func f() -> [Int] { g }
                }
                """
            #expect(Self.changes(text, [.result, .body]) == ["`g` returned []", "the whole body returned []"])
        }

        @Test func `an accessor belongs to its property or subscript, and one that writes gives nothing`() {
            let text = """
                struct Side {
                    var a: Int { get { return b } set { c() } }
                    var d: Int = 0 { didSet { e() } }
                    subscript(_ f: Int) -> Bool { get { return g } }
                    subscript(_ f: Side) -> Bool { h }
                    deinit { i() }
                }
                """
            #expect(
                Self.changes(text) == [
                    "the whole body returned 0", "`return b` returned 0", "the whole body deleted", "`c()` deleted", "`e()` deleted",
                    "the whole body returned false", "`return g` returned false", "`h` returned false", "the whole body returned false", "`i()` deleted",
                ]
            )
        }

        @Test func `an initializer that can fail returns nil, and any other is not left early`() {
            #expect(Self.changes("extension Side { init?(_ a: Int) { return nil } }") == ["the whole body returned nil"])
            #expect(Self.changes("extension Side { init?(_ a: Int) { b(); return } }") == ["the whole body returned nil", "`b()` deleted"])
            #expect(Self.changes("extension Side { init(_ a: Int) { b(); return } }") == ["`b()` deleted"])
        }

        @Test func `a property without a type has no default`() {
            #expect(Self.changes("struct Side { var a { return b } }").isEmpty)
        }

        @Test func `a call at the top of a file is left alone, and one in a closure is deleted`() {
            #expect(Self.changes("run()\nlet a = [1].map { b($0); return c($0) }") == ["`b($0)` deleted"])
        }
    }
#endif
