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

    @Suite struct `Test.Mutation.Declaration Tests` {
        static func names(_ text: Swift.String) -> [Swift.String] {
            Test::Test.Mutation.Source(text, file: "Side.swift").mutations.filter { $0.kind == .call }.map(\.identity.name)
        }

        @Test func `a place names the declaration and every type around it`() {
            let text = """
                final class Box {
                    init() { one() }
                    deinit { one() }
                    subscript(_ a: Int) -> Side { one(); return b }
                    var c: Side { one(); return b }
                    struct In { func a() { func b() { one() } } }
                }
                enum Kind { func a() { one() } }
                actor Line { func a() { one() } }
                extension Way.Out { func a() { one() } }
                func a() { one() }
                """
            #expect(
                Self.names(text)
                    == ["Box.init", "Box.deinit", "Box.subscript", "Box.c", "Box.In.a", "Kind.a", "Line.a", "Way.Out.a", "a"].map { "Side.swift \($0) call" }
            )
        }

        @Test func `a member of a type inside a public extension, and one that says so, is not public`() {
            let text = """
                public extension Box {
                    struct In { func a() { one() } }
                    package func b() { one() }
                    fileprivate func c() { one() }
                    internal func d() { one() }
                    subscript(_ e: Int) -> Side { one(); return f }
                    init() { one() }
                }
                public func g() { one() }
                open class Way { open func h() { one() } }
                func i() { one() }
                """
            let shown = Test::Test.Mutation.Source(text, file: "Side.swift").mutations.filter { $0.kind == .call && $0.isPublic }
            #expect(shown.map(\.position.line) == [6, 7, 9, 10])
        }

        @Test func `a value at the top of a file is read in every file, and one in a function only there`() {
            func lines(_ text: Swift.String, _ beside: Swift.String) -> [Text::Text.Line.Number] {
                Test::Test.Mutation.Source(text, file: "Side.swift", uses: .init([text, beside])).mutations.filter { $0.kind == .condition }.map(\.position.line)
            }
            let top = "let room = a == b ? 1 : 2\nfunc c() { d.reserveCapacity(room) }"
            #expect(lines(top, "func e() { log(d) }") == [])
            #expect(lines(top, "func e() { log(room) }") == [1])
            let inside = "func c() {\n    let room = a == b ? 1 : 2\n    d.reserveCapacity(room)\n}"
            #expect(lines(inside, "func e() { log(room) }") == [])
            #expect(lines(inside.replacing("(room)", with: "(room); log(room)"), "") == [2])
        }

        @Test func `a place names the kind of its break`() {
            let mutations = Test::Test.Mutation.Source("func a() -> Int { if b == 1 { c() }; return 2 }", file: "Side.swift").mutations
            #expect(Swift.Set(mutations.map(\.identity.name)) == Swift.Set(["comparison", "condition", "result", "call", "body"].map { "Side.swift a \($0)" }))
        }

        @Test(arguments: ["description", "debugDescription", "errorDescription"])
        func `a text for people is not broken, also beside another value`(name: Swift.String) {
            let mutations = Test::Test.Mutation.Source("struct Side { var \(name): String { one(); return a }; var b: Int { 1 } }", file: "Side.swift").mutations
            #expect(mutations.map(\.change) == ["`1` returned 0", "the whole body returned 0"])
        }
    }
#endif
