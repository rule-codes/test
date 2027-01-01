#if Differential && Property
    import Arbitrary
    import Byte
    import Test
    import Test_Differential
    import Standard_Library_Extensions_Test_Support
    import Testing

    @Suite(.hang)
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

        @Test
        func `a difference on inputs of one length keeps that length in the smallest input`() {
            #expect {
                try Test::Test.Differential.check(
                    Test::Test.Property(count: 1, seed: 7),
                    on: Test::Test.Differential.inputs(length: 40)
                ) { _ in
                    []
                } against: { (input: [Byte]) throws(Never) in
                    input
                }
            } throws: { error in
                let failure = error as? Test::Test.Property.Failure<[Byte], Test::Test.Differential.Difference<Never>>
                guard case .falsified(let found) = failure else { return false }
                return found.smallest.count == 40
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

            private static func text(_ value: String) -> [Byte] {
                value.utf8.map { Byte(bitPattern: $0) }
            }

            @Test
            func `libcrypto answers the HMAC of RFC 4231 test case 2`() throws {
                let code = try Test::Test.Differential.Libcrypto.HMAC(.sha256)
                #expect(
                    try code(Self.text("what do ya want for nothing?"), key: Self.text("Jefe"))
                        == Self.bytes("5bdcc146bf60754e6a042426089575c75a003f089d2739839dec58b964ec3843")
                )
                #expect(try code([], key: []).count == 32)
            }

            @Test
            func `libcrypto answers the HKDF keys of RFC 5869 test cases 1 and 3`() throws {
                let hkdf = try Test::Test.Differential.Libcrypto.HKDF(.sha256)
                let material = Self.bytes("0b0b0b0b0b0b0b0b0b0b0b0b0b0b0b0b0b0b0b0b0b0b")
                let first = try hkdf(
                    material,
                    salt: Self.bytes("000102030405060708090a0b0c"),
                    info: Self.bytes("f0f1f2f3f4f5f6f7f8f9"),
                    length: 42
                )
                #expect(first == Self.bytes("3cb25f25faacd57a90434f64d0362f2a2d2d0a90cf1a5a4c5db02d56ecc4c5bf34007208d5b887185865"))
                #expect(
                    try hkdf(material, salt: [], info: [], length: 42)
                        == Self.bytes("8da4e775a563c18f715f802a063c5a31b8a11f5c5ee1879ec3454e5f3c738d2d9d201395faa4b61a96c8")
                )
                #expect(try hkdf([], salt: [], info: [], length: 1).count == 1)
            }

            @Test
            func `libcrypto answers the PBKDF2 keys of the password and salt vectors`() throws {
                let pbkdf2 = try Test::Test.Differential.Libcrypto.PBKDF2(.sha256)
                let password = Self.text("password")
                let salt = Self.text("salt")
                #expect(
                    try pbkdf2(password, salt: salt, iterations: 1, length: 32)
                        == Self.bytes("120fb6cffcf8b32c43e7225256c4f837a86548c92ccc35480805987cb70be17b")
                )
                #expect(
                    try pbkdf2(password, salt: salt, iterations: 2, length: 32)
                        == Self.bytes("ae4d0c95af6b46d32d0adff928f06dd02a303f8ef3c251dfd6e2d85a95474c43")
                )
                #expect(try pbkdf2([], salt: [], iterations: 1, length: 1).count == 1)
            }

            @Test
            func `libxcrypt answers a bcrypt vector of Openwall`() throws {
                let crypt = try Test::Test.Differential.Libxcrypt()
                let hash = "$2a$05$CCCCCCCCCCCCCCCCCCCCC.E5YPO9kmyuRGyh0XouQYb4YMJKvyOeW"
                #expect(try crypt(Self.bytes("552a55"), setting: String(hash.prefix(29))) == hash)
            }

            @Test
            func `libcrypto answers the P-256 signature of RFC 6979 appendix A.2.5 under its nonce`() throws {
                let ecdsa = try Test::Test.Differential.Libcrypto.ECDSA(.p256)
                let curve = try Test::Test.Differential.Libcrypto.Curve(.p256)
                let secretKey = Self.bytes("c9afa9d845ba75166b5c215767b1d6934e50c3db36e89b127b8a622b120f6721")
                let digest = try Test::Test.Differential.Libcrypto(.sha256)(Self.text("sample"))
                let expected = Self.bytes(
                    "efd48b2aacb6a8fd1140dd9cd45e81d69d2c877b56aaf991c34d0ea84eaf3716"
                        + "f7cb1c942d657c41d436c7a1b6e29f65f3e900dbb9aff4064dc4ab2f843acda8"
                )

                let signature = try ecdsa.signature(
                    of: digest,
                    secretKey: secretKey,
                    nonce: Self.bytes("a6e3c57dd01abe90086538398355dd4c3b17aa873382b0f24d6129493d8aad60")
                )
                let publicKey = try #require(try curve.`public`(of: secretKey))
                var changed = expected
                changed[0] = Byte(bitPattern: changed[0].bitPattern ^ 1)

                #expect(signature == expected)
                #expect(try ecdsa.verifies(expected, of: digest, publicKey: publicKey))
                #expect(try !ecdsa.verifies(changed, of: digest, publicKey: publicKey))
                #expect(try ecdsa.verifies(ecdsa.signature(of: digest, secretKey: secretKey), of: digest, publicKey: publicKey))
            }

            @Test
            func `libcrypto answers the Ed25519 signature of RFC 8032 section 7.1 test 1`() throws {
                let ed25519 = try Test::Test.Differential.Libcrypto.Ed25519()
                let secretKey = Self.bytes("9d61b19deffd5a60ba844af492ec2cc44449c5697b326919703bac031cae7f60")
                let publicKey = Self.bytes("d75a980182b10ab7d54bfed3c964073a0ee172f3daa62325af021a68f707511a")
                let expected = Self.bytes(
                    "e5564300c360ac729086e2cc806e828a84877f1eb8e5d974d873e06522490155"
                        + "5fb8821590a33bacc61e39701cf9b46bd25bf5f0595bbe24655141438e7a100b"
                )
                var changed = expected
                changed[0] = Byte(bitPattern: changed[0].bitPattern ^ 1)

                #expect(try ed25519.`public`(of: secretKey) == publicKey)
                #expect(try ed25519.signature(of: [], secretKey: secretKey) == expected)
                #expect(try ed25519.verifies(expected, of: [], publicKey: publicKey))
                #expect(try !ed25519.verifies(changed, of: [], publicKey: publicKey))
            }

            @Test(arguments: [false, true])
            func `libcrypto verifies what it signs with RSA and refuses a changed byte`(probabilistic: Bool) throws {
                let rsa = try Test::Test.Differential.Libcrypto.RSA()
                let key = try rsa.key(bits: 2048)
                let padding: Test::Test.Differential.Libcrypto.RSA.Padding =
                    probabilistic ? .pss(saltLength: 32) : .pkcs1
                let digest = try Test::Test.Differential.Libcrypto(.sha256)(Self.text("abc"))

                let signature = try rsa.signature(of: digest, key: key, .sha256, padding)
                var changed = signature
                changed[1] = Byte(bitPattern: changed[1].bitPattern ^ 1)

                #expect(key.modulus.count == 256)
                #expect(try rsa.verifies(signature, of: digest, key: key, .sha256, padding))
                #expect(try !rsa.verifies(changed, of: digest, key: key, .sha256, padding))
            }
        #endif
    }
#endif
