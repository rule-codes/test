#if Differential && Property
    #if os(Linux)
        public import Byte
        public import Test

        extension Test.Differential.Libcrypto {
            @safe public struct ECDSA {
                private let curve: Curve.Name
                private let number: Number
                private let keys: Keys
                private let points: Points
                private let signatures: Signatures

                public init(_ curve: Curve.Name) throws(Test.Differential.Libcrypto.Error) {
                    let library = try Test.Differential.Loaded(Test.Differential.Libcrypto.name)
                    self.curve = curve
                    self.number = try Number(library)
                    self.keys = try Keys(library)
                    self.points = try Points(library)
                    self.signatures = try Signatures(library)
                }
            }
        }

        extension Test.Differential.Libcrypto.ECDSA {
            private func key(secret: [Byte]?, public encoded: [Byte]?) throws(Test.Differential.Libcrypto.Error) -> OpaquePointer? {
                guard let key = unsafe keys.named(curve.identifier) else { throw .failed }
                if let secret {
                    let value = try unsafe number.made(secret)
                    defer { unsafe number.release(value) }
                    guard unsafe keys.setSecret(key, value) == 1 else {
                        unsafe keys.release(key)
                        return nil
                    }
                }
                if let encoded {
                    let group = unsafe keys.group(key)
                    guard let point = unsafe points.make(group) else { throw .failed }
                    defer { unsafe points.release(point) }
                    let status = encoded.withUnsafeBytes { buffer in
                        unsafe points.read(group, point, buffer.baseAddress?.assumingMemoryBound(to: UInt8.self), buffer.count, nil)
                    }
                    guard status == 1, unsafe keys.setPublic(key, point) == 1 else {
                        unsafe keys.release(key)
                        return nil
                    }
                }
                return unsafe key
            }

            private func encoded(_ signature: OpaquePointer) throws(Test.Differential.Libcrypto.Error) -> [Byte] {
                var r: OpaquePointer?
                var s: OpaquePointer?
                unsafe signatures.parts(signature, &r, &s)
                return try unsafe number.bytes(r, count: curve.length) + number.bytes(s, count: curve.length)
            }

            public func signature(of digest: [Byte], secretKey: [Byte]) throws(Test.Differential.Libcrypto.Error) -> [Byte] {
                guard let key = try unsafe key(secret: secretKey, public: nil) else { throw .failed }
                defer { unsafe keys.release(key) }
                let made = digest.withUnsafeBytes { buffer in
                    unsafe signatures.sign(buffer.baseAddress, CInt(buffer.count), key)
                }
                guard let made = unsafe made else { throw .failed }
                defer { unsafe signatures.release(made) }
                return try unsafe encoded(made)
            }

            public func signature(
                of digest: [Byte],
                secretKey: [Byte],
                nonce: [Byte]
            ) throws(Test.Differential.Libcrypto.Error) -> [Byte] {
                guard let key = try unsafe key(secret: secretKey, public: nil) else { throw .failed }
                defer { unsafe keys.release(key) }
                let group = unsafe keys.group(key)
                let order = unsafe points.order(group)
                guard let context = unsafe points.makeContext() else { throw .failed }
                defer { unsafe points.releaseContext(context) }
                let k = try unsafe number.made(nonce)
                defer { unsafe number.release(k) }
                let x = try unsafe number.made([])
                defer { unsafe number.release(x) }
                let r = try unsafe number.made([])
                defer { unsafe number.release(r) }
                let inverse = try unsafe number.made([])
                defer { unsafe number.release(inverse) }
                guard let point = unsafe points.make(group) else { throw .failed }
                defer { unsafe points.release(point) }
                guard
                    unsafe points.multiply(group, point, k, nil, nil, context) == 1,
                    unsafe points.affine(group, point, x, nil, context) == 1,
                    unsafe points.reduce(r, x, order, context) == 1,
                    unsafe points.invert(inverse, k, order, context) != nil
                else { throw .failed }
                let made = digest.withUnsafeBytes { buffer in
                    unsafe signatures.signGiven(buffer.baseAddress, CInt(buffer.count), inverse, r, key)
                }
                guard let made = unsafe made else { throw .failed }
                defer { unsafe signatures.release(made) }
                return try unsafe encoded(made)
            }

            public func verifies(
                _ signature: [Byte],
                of digest: [Byte],
                publicKey: [Byte]
            ) throws(Test.Differential.Libcrypto.Error) -> Bool {
                guard signature.count == 2 * curve.length else { return false }
                guard let key = try unsafe key(secret: nil, public: publicKey) else { return false }
                defer { unsafe keys.release(key) }
                guard let made = unsafe signatures.make() else { throw .failed }
                defer { unsafe signatures.release(made) }
                let r = try unsafe number.made(Array(signature.prefix(curve.length)))
                let s = try unsafe number.made(Array(signature.suffix(curve.length)))
                guard unsafe signatures.set(made, r, s) == 1 else { throw .failed }
                return digest.withUnsafeBytes { buffer in
                    unsafe signatures.verify(buffer.baseAddress, CInt(buffer.count), made, key)
                } == 1
            }
        }

        extension Test.Differential.Libcrypto.ECDSA: Swift.Sendable {}
    #endif
#endif
