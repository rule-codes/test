#if Differential && Property
    #if os(Linux)
        public import Byte
        public import Test

        extension Test.Differential.Libcrypto {
            @safe public struct X25519 {
                private let privateKey: Raw
                private let publicKey: Raw
                private let raw: Public
                private let context: Context
                private let initialize: Initialize
                private let setPeer: Peer
                private let derive: Public
                private let releaseKey: Release
                private let releaseContext: Release

                public init() throws(Test.Differential.Libcrypto.Error) {
                    let library = try Test.Differential.Loaded(Test.Differential.Libcrypto.name)
                    // SAFETY: each type is the declaration of its function in evp.h of libcrypto 3.
                    unsafe self.privateKey = try unsafe library.function("EVP_PKEY_new_raw_private_key", as: Raw.self)
                    unsafe self.publicKey = try unsafe library.function("EVP_PKEY_new_raw_public_key", as: Raw.self)
                    unsafe self.raw = try unsafe library.function("EVP_PKEY_get_raw_public_key", as: Public.self)
                    unsafe self.context = try unsafe library.function("EVP_PKEY_CTX_new", as: Context.self)
                    unsafe self.initialize = try unsafe library.function("EVP_PKEY_derive_init", as: Initialize.self)
                    unsafe self.setPeer = try unsafe library.function("EVP_PKEY_derive_set_peer", as: Peer.self)
                    unsafe self.derive = try unsafe library.function("EVP_PKEY_derive", as: Public.self)
                    unsafe self.releaseKey = try unsafe library.function("EVP_PKEY_free", as: Release.self)
                    unsafe self.releaseContext = try unsafe library.function("EVP_PKEY_CTX_free", as: Release.self)
                }
            }
        }

        extension Test.Differential.Libcrypto.X25519 {
            private static var type: CInt { 1034 }

            private func key(_ bytes: [Byte], _ make: Raw) throws(Test.Differential.Libcrypto.Error) -> OpaquePointer {
                let made = bytes.withUnsafeBytes { buffer in
                    unsafe make(Self.type, nil, buffer.baseAddress?.assumingMemoryBound(to: UInt8.self), buffer.count)
                }
                guard let made = unsafe made else { throw .failed }
                return unsafe made
            }

            public func `public`(of secretKey: [Byte]) throws(Test.Differential.Libcrypto.Error) -> [Byte] {
                let own = try unsafe key(secretKey, privateKey)
                defer { unsafe releaseKey(own) }
                var output = [UInt8](repeating: 0, count: 32)
                var count = 32
                let status = output.withUnsafeMutableBufferPointer { result in
                    unsafe raw(own, result.baseAddress, &count)
                }
                guard status == 1 else { throw .failed }
                return output.map { Byte(bitPattern: $0) }
            }

            public func secret(of secretKey: [Byte], with other: [Byte]) throws(Test.Differential.Libcrypto.Error) -> [Byte]? {
                let own = try unsafe key(secretKey, privateKey)
                defer { unsafe releaseKey(own) }
                let peer = try unsafe key(other, publicKey)
                defer { unsafe releaseKey(peer) }
                guard let work = unsafe context(own, nil) else { throw .failed }
                defer { unsafe releaseContext(work) }
                guard unsafe initialize(work) == 1, unsafe setPeer(work, peer) == 1 else { throw .failed }
                var output = [UInt8](repeating: 0, count: 32)
                var count = 32
                let status = output.withUnsafeMutableBufferPointer { result in
                    unsafe derive(work, result.baseAddress, &count)
                }
                guard status == 1 else { return nil }
                return output.map { Byte(bitPattern: $0) }
            }
        }

        extension Test.Differential.Libcrypto.X25519 {
            private typealias Raw = @convention(c) (CInt, OpaquePointer?, UnsafePointer<UInt8>?, Int) -> OpaquePointer?

            private typealias Public = @convention(c) (OpaquePointer?, UnsafeMutablePointer<UInt8>?, UnsafeMutablePointer<Int>?) -> CInt

            private typealias Context = @convention(c) (OpaquePointer?, OpaquePointer?) -> OpaquePointer?

            private typealias Initialize = @convention(c) (OpaquePointer?) -> CInt

            private typealias Peer = @convention(c) (OpaquePointer?, OpaquePointer?) -> CInt

            private typealias Release = @convention(c) (OpaquePointer?) -> Void
        }

        extension Test.Differential.Libcrypto.X25519: Swift.Sendable {}
    #endif
#endif
