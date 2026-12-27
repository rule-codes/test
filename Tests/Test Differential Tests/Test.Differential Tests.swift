#if Differential && Property
    import Arbitrary
    import Byte
    import Test
    import Test_Differential
    import Testing

    @Suite(.timeLimit(.minutes(1)))
    struct `Test.Differential Tests` {
        @Test
        func `the inputs have every length up to the eighth block`() throws {
            var lengths: Set<Int> = []
            try Test::Test.Property(count: 20_000, seed: 1).check(Test::Test.Differential.inputs(block: 64)) {
                (input: [Byte]) throws(Never) in
                lengths.insert(input.count)
            }
            #expect(Set(0...512).isSubset(of: lengths))
        }

        @Test
        func `a difference fails with the seed and the smallest input`() {
            #expect {
                try Test::Test.Differential.check(Test::Test.Property(count: 100, seed: 7), block: 64) { input in
                    input.isEmpty ? input : Array(input.dropLast())
                } against: { (input: [Byte]) throws(Never) in
                    input
                }
            } throws: { error in
                String(describing: error).contains("seed 7")
            }
        }

        #if os(Linux)
            @Test
            func `libcrypto answers the digest of abc`() throws {
                let digest = try Test::Test.Differential.Libcrypto(.sha256)
                let abc = "abc".utf8.map { Byte(bitPattern: $0) }
                let expected: [UInt8] = [
                    0xba, 0x78, 0x16, 0xbf, 0x8f, 0x01, 0xcf, 0xea, 0x41, 0x41, 0x40, 0xde, 0x5d, 0xae, 0x22, 0x23,
                    0xb0, 0x03, 0x61, 0xa3, 0x96, 0x17, 0x7a, 0x9c, 0xb4, 0x10, 0xff, 0x61, 0xf2, 0x00, 0x15, 0xad,
                ]
                #expect(try digest(abc) == expected.map { Byte(bitPattern: $0) })
            }

            @Test(arguments: Test::Test.Differential.Libcrypto.Algorithm.allCases)
            func `libcrypto has each digest`(_ algorithm: Test::Test.Differential.Libcrypto.Algorithm) throws {
                let digest = try Test::Test.Differential.Libcrypto(algorithm)
                #expect(try !digest([]).isEmpty)
            }
        #endif
    }
#endif
