#if Differential && Property
    #if os(Linux)
        public import Byte
        public import Cardinal
        public import Test

        extension Test.Differential.Libcrypto {
            @safe public struct HKDF {
                private let context: Context
                private let initialize: Initialize
                private let setMessage: SetMessage
                private let setSalt: SetBytes
                private let setKey: SetBytes
                private let addInfo: SetBytes
                private let derive: Derive
                private let release: Release
                private let message: OpaquePointer

                public init(_ algorithm: Algorithm) throws(Test.Differential.Libcrypto.Error) {
                    let library = try Test.Differential.Loaded(Test.Differential.Libcrypto.name)
                    // SAFETY: each type is the declaration of its function in evp.h and kdf.h of libcrypto 3.
                    unsafe self.context = try unsafe library.function("EVP_PKEY_CTX_new_id", as: Context.self)
                    unsafe self.initialize = try unsafe library.function("EVP_PKEY_derive_init", as: Initialize.self)
                    unsafe self.setMessage = try unsafe library.function("EVP_PKEY_CTX_set_hkdf_md", as: SetMessage.self)
                    unsafe self.setSalt = try unsafe library.function("EVP_PKEY_CTX_set1_hkdf_salt", as: SetBytes.self)
                    unsafe self.setKey = try unsafe library.function("EVP_PKEY_CTX_set1_hkdf_key", as: SetBytes.self)
                    unsafe self.addInfo = try unsafe library.function("EVP_PKEY_CTX_add1_hkdf_info", as: SetBytes.self)
                    unsafe self.derive = try unsafe library.function("EVP_PKEY_derive", as: Derive.self)
                    unsafe self.release = try unsafe library.function("EVP_PKEY_CTX_free", as: Release.self)
                    unsafe self.message = try unsafe Test.Differential.Libcrypto.message(algorithm, in: library)
                }
            }
        }

        extension Test.Differential.Libcrypto.HKDF {
            private typealias Context = @convention(c) (CInt, OpaquePointer?) -> OpaquePointer?

            private typealias Initialize = @convention(c) (OpaquePointer?) -> CInt

            private typealias SetMessage = @convention(c) (OpaquePointer?, OpaquePointer?) -> CInt

            private typealias SetBytes = @convention(c) (OpaquePointer?, UnsafeRawPointer?, CInt) -> CInt

            private typealias Derive = @convention(c) (OpaquePointer?, UnsafeMutablePointer<UInt8>?, UnsafeMutablePointer<Int>?) -> CInt

            private typealias Release = @convention(c) (OpaquePointer?) -> Void

            private static var type: CInt { 1036 }

            private func set(_ work: OpaquePointer, _ bytes: [Byte], _ setter: SetBytes) -> CInt {
                bytes.withUnsafeBytes { buffer in
                    unsafe setter(work, buffer.baseAddress, CInt(buffer.count))
                }
            }

            public func callAsFunction(
                _ keyingMaterial: [Byte],
                salt: [Byte],
                info: [Byte],
                length: Cardinal
            ) throws(Test.Differential.Libcrypto.Error) -> [Byte] {
                guard let wanted = Int(exactly: UInt(length)) else { throw .failed }
                guard let work = unsafe context(Self.type, nil) else { throw .failed }
                defer { unsafe release(work) }
                guard
                    unsafe initialize(work) == 1,
                    unsafe setMessage(work, message) == 1,
                    unsafe set(work, salt, setSalt) == 1,
                    unsafe set(work, keyingMaterial, setKey) == 1,
                    unsafe set(work, info, addInfo) == 1
                else { throw .failed }
                var output = [UInt8](repeating: 0, count: wanted)
                var count = wanted
                let status = output.withUnsafeMutableBufferPointer { result in
                    unsafe derive(work, result.baseAddress, &count)
                }
                guard status == 1, count == wanted else { throw .failed }
                return output.map { Byte(bitPattern: $0) }
            }
        }
    #endif
#endif
