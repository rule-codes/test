#if Coverage || Mutation
    import Byte
    import Test
    import Test_Coverage
    import Testing

    @Suite struct `Test.Coverage.Profile Tests` {
        static func profile(counters: [Swift.UInt64], records: Swift.Int = 1, identifiers: Swift.UInt64 = 0) -> [Byte] {
            var header = [Swift.UInt64](repeating: 0, count: 16)
            header[0] = 0xff6c_7072_6f66_7281
            header[1] = 10
            header[2] = identifiers
            header[3] = Swift.UInt64(records)
            header[5] = Swift.UInt64(counters.count)
            let words = header + [Swift.UInt64](repeating: 7, count: 8 * records) + counters
            return words.flatMap { word in (0..<8).map { Byte(bitPattern: Swift.UInt8(truncatingIfNeeded: word >> (8 * $0))) } }
        }

        @Test func `a counter past the limit of llvm-profdata is capped, and every other one, a zero too, stays`() throws {
            let limit = Test::Test.Coverage.Profile.limit
            let capped = try #require(Test::Test.Coverage.Profile(capping: Self.profile(counters: [0, 1, limit, limit + 1, .max])))
            #expect(capped.bytes == Self.profile(counters: [0, 1, limit, limit, limit]))
            let names = [Byte](repeating: Byte(bitPattern: 0x5a), count: 5)
            #expect(Test::Test.Coverage.Profile(capping: Self.profile(counters: [.max]) + names)?.bytes == Self.profile(counters: [limit]) + names)
        }

        @Test func `what is no raw profile of the known version is left alone`() {
            #expect(Test::Test.Coverage.Profile(capping: Swift.Array(Self.profile(counters: [1]).dropLast(8))) == nil)
            #expect(Test::Test.Coverage.Profile(capping: []) == nil)
            #expect(Test::Test.Coverage.Profile(capping: Self.profile(counters: [1], identifiers: 1 << 20)) == nil)
        }

        @Test func `a profile that is a header alone is one`() {
            let empty = Self.profile(counters: [], records: 0)
            #expect(Test::Test.Coverage.Profile(capping: empty)?.bytes == empty)
        }
    }
#endif
