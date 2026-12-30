#if Differential && Property
    #if os(Linux)
        public import Byte
        public import Test

        extension Test.Differential.Libcrypto {
            @safe public struct Ed25519 {
                private let privateKey: Raw
                private let publicKey: Raw
                private let raw: Public
                private let releaseKey: Release
                private let context: Context
                private let releaseContext: Release
                private let signStart: Start
                private let sign: Sign
                private let verifyStart: Start
                private let verify: Verify

                public init() throws(Test.Differential.Libcrypto.Error) {
                    let library = try Test.Differential.Loaded(Test.Differential.Libcrypto.name)
                    // SAFETY: each type is the declaration of its function in evp.h of libcrypto 3.
                    unsafe self.privateKey = try unsafe library.function("EVP_PKEY_new_raw_private_key", as: Raw.self)
                    unsafe self.publicKey = try unsafe library.function("EVP_PKEY_new_raw_public_key", as: Raw.self)
                    unsafe self.raw = try unsafe library.function("EVP_PKEY_get_raw_public_key", as: Public.self)
                    unsafe self.releaseKey = try unsafe library.function("EVP_PKEY_free", as: Release.self)
                    unsafe self.context = try unsafe library.function("EVP_MD_CTX_new", as: Context.self)
                    unsafe self.releaseContext = try unsafe library.function("EVP_MD_CTX_free", as: Release.self)
                    unsafe self.signStart = try unsafe library.function("EVP_DigestSignInit", as: Start.self)
                    unsafe self.sign = try unsafe library.function("EVP_DigestSign", as: Sign.self)
                    unsafe self.verifyStart = try unsafe library.function("EVP_DigestVerifyInit", as: Start.self)
                    unsafe self.verify = try unsafe library.function("EVP_DigestVerify", as: Verify.self)
                }
            }
        }

        extension Test.Differential.Libcrypto.Ed25519 {
            private static var type: CInt { 1087 }

            private func key(_ bytes: [Byte], _ make: Raw) -> OpaquePointer? {
                bytes.withUnsafeBytes { buffer in
                    unsafe make(Self.type, nil, buffer.baseAddress?.assumingMemoryBound(to: UInt8.self), buffer.count)
                }
            }

            public func `public`(of secretKey: [Byte]) throws(Test.Differential.Libcrypto.Error) -> [Byte] {
                guard let own = unsafe key(secretKey, privateKey) else { throw .failed }
                defer { unsafe releaseKey(own) }
                var output = [UInt8](repeating: 0, count: 32)
                var count = 32
                let status = output.withUnsafeMutableBufferPointer { result in
                    unsafe raw(own, result.baseAddress, &count)
                }
                guard status == 1 else { throw .failed }
                return output.map { Byte(bitPattern: $0) }
            }

            public func signature(of message: [Byte], secretKey: [Byte]) throws(Test.Differential.Libcrypto.Error) -> [Byte] {
                guard let own = unsafe key(secretKey, privateKey) else { throw .failed }
                defer { unsafe releaseKey(own) }
                guard let work = unsafe context() else { throw .failed }
                defer { unsafe releaseContext(work) }
                guard unsafe signStart(work, nil, nil, nil, own) == 1 else { throw .failed }
                var output = [UInt8](repeating: 0, count: 64)
                var count = 64
                let status = message.withUnsafeBytes { text in
                    output.withUnsafeMutableBufferPointer { result in
                        unsafe sign(work, result.baseAddress, &count, text.baseAddress, text.count)
                    }
                }
                guard status == 1, count == 64 else { throw .failed }
                return output.map { Byte(bitPattern: $0) }
            }

            public func verifies(
                _ signature: [Byte],
                of message: [Byte],
                publicKey encoded: [Byte]
            ) throws(Test.Differential.Libcrypto.Error) -> Bool {
                guard let own = unsafe key(encoded, publicKey) else { return false }
                defer { unsafe releaseKey(own) }
                guard let work = unsafe context() else { throw .failed }
                defer { unsafe releaseContext(work) }
                guard unsafe verifyStart(work, nil, nil, nil, own) == 1 else { return false }
                return signature.withUnsafeBytes { made in
                    message.withUnsafeBytes { text in
                        unsafe verify(work, made.baseAddress, made.count, text.baseAddress, text.count)
                    }
                } == 1
            }
        }

        extension Test.Differential.Libcrypto.Ed25519 {
            private typealias Raw = @convention(c) (CInt, OpaquePointer?, UnsafePointer<UInt8>?, Int) -> OpaquePointer?

            private typealias Public = @convention(c) (OpaquePointer?, UnsafeMutablePointer<UInt8>?, UnsafeMutablePointer<Int>?) -> CInt

            private typealias Release = @convention(c) (OpaquePointer?) -> Void

            private typealias Context = @convention(c) () -> OpaquePointer?

            private typealias Start =
                @convention(c) (OpaquePointer?, UnsafeMutableRawPointer?, OpaquePointer?, OpaquePointer?, OpaquePointer?) -> CInt

            private typealias Sign =
                @convention(c) (OpaquePointer?, UnsafeMutablePointer<UInt8>?, UnsafeMutablePointer<Int>?, UnsafeRawPointer?, Int) -> CInt

            private typealias Verify = @convention(c) (OpaquePointer?, UnsafeRawPointer?, Int, UnsafeRawPointer?, Int) -> CInt
        }

        extension Test.Differential.Libcrypto.Ed25519: Swift.Sendable {}
    #endif
#endif
