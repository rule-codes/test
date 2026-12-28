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
        func `the inputs of one length all have it`() throws {
            var values: Set<[Byte]> = []
            try Test::Test.Property(count: 100, seed: 1).check(Test::Test.Differential.inputs(length: 40)) {
                (input: [Byte]) throws(Never) in
                #expect(input.count == 40)
                values.insert(input)
            }
            #expect(values.count == 100)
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
            func `libcrypto enciphers the block of FIPS 197 and deciphers it again`() throws {
                let cipher = try Test::Test.Differential.Libcrypto.Cipher(.aes128ECB)
                let key = (0..<16).map { Byte(bitPattern: UInt8($0)) }
                let plain = (0..<16).map { Byte(bitPattern: UInt8($0 * 0x11)) }
                let enciphered: [UInt8] = [
                    0x69, 0xc4, 0xe0, 0xd8, 0x6a, 0x7b, 0x04, 0x30, 0xd8, 0xcd, 0xb7, 0x80, 0x70, 0xb4, 0xc5, 0x5a,
                ]

                let text = try cipher.encrypt(plain, key: key)

                #expect(text == enciphered.map { Byte(bitPattern: $0) })
                #expect(try cipher.decrypt(text, key: key) == plain)
            }

            @Test(arguments: [Test::Test.Differential.Libcrypto.Cipher.Name.aes256GCM, .chaCha20Poly1305])
            func `libcrypto opens what it sealed and refuses a changed tag`(
                name: Test::Test.Differential.Libcrypto.Cipher.Name
            ) throws {
                let cipher = try Test::Test.Differential.Libcrypto.Cipher(name)
                let key = [Byte](repeating: Byte(bitPattern: 1), count: 32)
                let nonce = [Byte](repeating: Byte(bitPattern: 2), count: 12)
                let plain = "abc".utf8.map { Byte(bitPattern: $0) }

                let sealed = try cipher.seal(plain, key: key, nonce: nonce, associated: plain)
                var changed = sealed.tag
                changed[0] = Byte(bitPattern: changed[0].bitPattern ^ 1)

                #expect(try cipher.open(sealed.text, tag: sealed.tag, key: key, nonce: nonce, associated: plain) == plain)
                #expect(try cipher.open(sealed.text, tag: changed, key: key, nonce: nonce, associated: plain) == nil)
            }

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

            private static func bytes(_ hex: String) -> [Byte] {
                stride(from: 0, to: hex.count, by: 2).map { offset in
                    let start = hex.index(hex.startIndex, offsetBy: offset)
                    let end = hex.index(start, offsetBy: 2)
                    return Byte(bitPattern: UInt8(hex[start..<end], radix: 16) ?? 0)
                }
            }

            @Test
            func `libcrypto answers the X25519 keys of RFC 7748 section 6 point 1`() throws {
                let x25519 = try Test::Test.Differential.Libcrypto.X25519()
                let alice = Self.bytes("77076d0a7318a57d3c16c17251b26645df4c2f87ebc0992ab177fba51db92c2a")
                let bob = Self.bytes("de9edb7d7b7dc1b4d35b61c2ece435373f8343c85b78674dadfc7e146f882b4f")
                let shared = Self.bytes("4a5d9d5ba4ce2de1728e3bf480350f25e07e21c947d19e3376f09b3c1e161742")
                #expect(
                    try x25519.`public`(of: alice)
                        == Self.bytes("8520f0098930a754748b7ddcb43ef75a0dbf3a0d26381af4eba4a98eaa9b4e6a")
                )
                #expect(try x25519.secret(of: alice, with: bob) == shared)
                #expect(try x25519.secret(of: alice, with: [Byte](repeating: Byte(bitPattern: 0), count: 32)) == nil)
            }

            @Test(arguments: Test::Test.Differential.Libcrypto.Curve.Name.allCases)
            func `libcrypto multiplies on each curve, and both sides agree`(_ name: Test::Test.Differential.Libcrypto.Curve.Name) throws {
                let curve = try Test::Test.Differential.Libcrypto.Curve(name)
                let first = [Byte](repeating: Byte(bitPattern: 0x11), count: name.length)
                let second = [Byte](repeating: Byte(bitPattern: 0x22), count: name.length)
                let one = try #require(try curve.`public`(of: first))
                let other = try #require(try curve.`public`(of: second))
                let shared = try #require(try curve.secret(of: first, with: other))
                #expect(try curve.secret(of: second, with: one) == shared)
                #expect(try curve.`public`(of: [Byte](repeating: Byte(bitPattern: 0), count: name.length)) == nil)
                #expect(try curve.`public`(of: [Byte](repeating: Byte(bitPattern: 0xff), count: name.length)) == nil)
                var off = other
                let last = try #require(off.indices.last)
                off[last] = Byte(bitPattern: off[last].bitPattern ^ 1)
                #expect(try curve.secret(of: first, with: off) == nil)
            }

            @Test
            func `libcrypto answers the first Blowfish vector of Eric Young`() throws {
                let blowfish = try Test::Test.Differential.Libcrypto.Blowfish()
                let zero = Self.bytes("0000000000000000")
                let cipher = Self.bytes("4ef997456198dd78")
                #expect(try blowfish.encrypted(zero, key: zero) == cipher)
                #expect(try blowfish.decrypted(cipher, key: zero) == zero)
            }

            @Test
            func `libxcrypt answers a bcrypt vector of Openwall`() throws {
                let crypt = try Test::Test.Differential.Libxcrypt()
                let hash = "$2a$05$CCCCCCCCCCCCCCCCCCCCC.E5YPO9kmyuRGyh0XouQYb4YMJKvyOeW"
                #expect(try crypt(Self.bytes("552a55"), setting: String(hash.prefix(29))) == hash)
            }
        #endif
    }
#endif
