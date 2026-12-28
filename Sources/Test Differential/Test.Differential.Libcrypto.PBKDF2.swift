#if Differential && Property
    #if os(Linux)
        public import Byte
        public import Cardinal
        public import Test

        extension Test.Differential.Libcrypto {
            @safe public struct PBKDF2 {
                private let derive: Derive
                private let message: OpaquePointer

                public init(_ algorithm: Algorithm) throws(Test.Differential.Libcrypto.Error) {
                    let library = try Test.Differential.Loaded(Test.Differential.Libcrypto.name)
                    // SAFETY: the type is the declaration of PKCS5_PBKDF2_HMAC in evp.h of libcrypto 3.
                    unsafe self.derive = try unsafe library.function("PKCS5_PBKDF2_HMAC", as: Derive.self)
                    unsafe self.message = try unsafe Test.Differential.Libcrypto.message(algorithm, in: library)
                }
            }
        }

        extension Test.Differential.Libcrypto.PBKDF2 {
            private typealias Derive =
                @convention(c) (
                    UnsafeRawPointer?, CInt, UnsafeRawPointer?, CInt, CInt, OpaquePointer?, CInt,
                    UnsafeMutablePointer<UInt8>?
                ) -> CInt

            public func callAsFunction(
                _ password: [Byte],
                salt: [Byte],
                iterations: Cardinal,
                length: Cardinal
            ) throws(Test.Differential.Libcrypto.Error) -> [Byte] {
                guard let rounds = CInt(exactly: UInt(iterations)), rounds > 0 else { throw .failed }
                guard let wanted = CInt(exactly: UInt(length)), wanted > 0 else { throw .failed }
                var output = [UInt8](repeating: 0, count: Int(wanted))
                let status = password.withUnsafeBytes { secret in
                    salt.withUnsafeBytes { grain in
                        output.withUnsafeMutableBufferPointer { result in
                            unsafe derive(
                                secret.baseAddress,
                                CInt(secret.count),
                                grain.baseAddress,
                                CInt(grain.count),
                                rounds,
                                message,
                                wanted,
                                result.baseAddress
                            )
                        }
                    }
                }
                guard status == 1 else { throw .failed }
                return output.map { Byte(bitPattern: $0) }
            }
        }
    #endif
#endif
