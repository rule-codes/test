#if Mutation
    import Cardinal
    import Tagged
    import Text
    import Source_Identity
    import Path
    import Test
    import Test_Mutation
    import Test_Coverage
    import Testing

    @Suite struct `Test.Mutation.Unrun Tests` {
        static func found(_ start: Text::Text.Location, _ end: Text::Text.Location, in sources: [Swift.String: Swift.String]) -> [Test::Test.Mutation.Unrun] {
            Test::Test.Mutation.Unrun.outermost([.init(file: "Side.swift", start: start, end: end, count: 0)], in: sources)
        }

        @Test func `a stretch at the top of a file has a place without a declaration`() {
            let found = Self.found(.init(line: 1, column: 6), .init(line: 1, column: 13), in: ["Side.swift": "if a { b() }"])
            #expect(found.map(\.text) == ["{ b() }"])
            #expect(found.map(\.identity.name) == ["Side.swift unrun"])
        }

        @Test func `a stretch of a file that is not given is left out`() {
            #expect(Self.found(.init(line: 1, column: 1), .init(line: 1, column: 2), in: ["Other.swift": "let a = 1"]).isEmpty)
        }

        @Test func `a stretch past the end of its file has a place and no text`() {
            let found = Self.found(.init(line: 7, column: 1), .init(line: 8, column: 2), in: ["Side.swift": "let a = 1"])
            #expect(found.map(\.text) == [""])
            #expect(found.map(\.identity.name) == ["Side.swift unrun"])
        }

        @Test func `two stretches that start together and end apart have places of their own`() {
            let text = ["Side.swift": "func a() { b(); c() }"]
            let short = Self.found(.init(line: 1, column: 12), .init(line: 1, column: 16), in: text)
            let long = Self.found(.init(line: 1, column: 12), .init(line: 1, column: 20), in: text)
            #expect(short.map(\.identity.name) == long.map(\.identity.name))
            #expect(short.map(\.identity.digest) != long.map(\.identity.digest))
        }
    }
#endif
