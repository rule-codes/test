#if Differential && Property
    #if os(Linux)
        public import Byte
        public import Cardinal
        public import Test

        extension Test.Differential.Libcrypto {
            @safe public struct RSA {
                let number: Number
                let keys: Keys
                let operations: Operations
                let library: Test.Differential.Loaded

                public init() throws(Test.Differential.Libcrypto.Error) {
                    let library = try Test.Differential.Loaded(Test.Differential.Libcrypto.name)
                    self.library = library
                    self.number = try Number(library)
                    self.keys = try Keys(library)
                    self.operations = try Operations(library)
                }
            }
        }

        extension Test.Differential.Libcrypto.RSA {
            public func key(bits: Cardinal) throws(Test.Differential.Libcrypto.Error) -> Key {
                guard let rsa = unsafe keys.make() else { throw .failed }
                defer { unsafe keys.release(rsa) }
                let exponent = try unsafe number.made([Byte(bitPattern: 1), Byte(bitPattern: 0), Byte(bitPattern: 1)])
                defer { unsafe number.release(exponent) }
                guard unsafe keys.generate(rsa, CInt(clamping: UInt(bits)), exponent, nil) == 1 else { throw .failed }
                var n: OpaquePointer?
                var e: OpaquePointer?
                var d: OpaquePointer?
                var p: OpaquePointer?
                var q: OpaquePointer?
                var first: OpaquePointer?
                var second: OpaquePointer?
                var coefficient: OpaquePointer?
                unsafe keys.parts(rsa, &n, &e, &d)
                unsafe keys.factors(rsa, &p, &q)
                unsafe keys.remainders(rsa, &first, &second, &coefficient)
                guard let whole = unsafe operations.make() else { throw .failed }
                let handle = unsafe Handle(whole, release: operations.release)
                guard unsafe operations.hold(whole, rsa) == 1 else { throw .failed }
                return Key(
                    modulus: try unsafe number.bytes(n),
                    publicExponent: try unsafe number.bytes(e),
                    privateExponent: try unsafe number.bytes(d),
                    prime1: try unsafe number.bytes(p),
                    prime2: try unsafe number.bytes(q),
                    exponent1: try unsafe number.bytes(first),
                    exponent2: try unsafe number.bytes(second),
                    coefficient: try unsafe number.bytes(coefficient),
                    handle: handle
                )
            }

            private func started(
                _ key: Key,
                _ algorithm: Test.Differential.Libcrypto.Algorithm,
                _ padding: Padding,
                _ start: Operations.Start
            ) throws(Test.Differential.Libcrypto.Error) -> OpaquePointer {
                let message = try unsafe Test.Differential.Libcrypto.message(algorithm, in: library)
                guard let work = unsafe operations.context(key.handle.address, nil) else { throw .failed }
                guard
                    unsafe start(work) == 1,
                    unsafe operations.setPadding(work, padding.identifier) == 1,
                    unsafe operations.setDigest(work, message) == 1,
                    unsafe salted(work, padding)
                else {
                    unsafe operations.releaseContext(work)
                    throw .failed
                }
                return unsafe work
            }

            private func salted(_ work: OpaquePointer, _ padding: Padding) -> Bool {
                switch padding {
                case .pkcs1: true
                case .pss(let saltLength): unsafe operations.setSalt(work, CInt(clamping: UInt(saltLength))) == 1
                }
            }

            public func signature(
                of digest: [Byte],
                key: Key,
                _ algorithm: Test.Differential.Libcrypto.Algorithm,
                _ padding: Padding
            ) throws(Test.Differential.Libcrypto.Error) -> [Byte] {
                let work = try unsafe started(key, algorithm, padding, operations.signStart)
                defer { unsafe operations.releaseContext(work) }
                var output = [UInt8](repeating: 0, count: key.modulus.count)
                var count = output.count
                let status = digest.withUnsafeBytes { text in
                    output.withUnsafeMutableBufferPointer { result in
                        unsafe operations.sign(work, result.baseAddress, &count, text.baseAddress, text.count)
                    }
                }
                guard status == 1, count == key.modulus.count else { throw .failed }
                return output.map { Byte(bitPattern: $0) }
            }

            public func verifies(
                _ signature: [Byte],
                of digest: [Byte],
                key: Key,
                _ algorithm: Test.Differential.Libcrypto.Algorithm,
                _ padding: Padding
            ) throws(Test.Differential.Libcrypto.Error) -> Bool {
                let work = try unsafe started(key, algorithm, padding, operations.verifyStart)
                defer { unsafe operations.releaseContext(work) }
                return signature.withUnsafeBytes { made in
                    digest.withUnsafeBytes { text in
                        unsafe operations.verify(work, made.baseAddress, made.count, text.baseAddress, text.count)
                    }
                } == 1
            }
        }
    #endif
#endif
