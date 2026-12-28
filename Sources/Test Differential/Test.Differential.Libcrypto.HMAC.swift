#if Differential && Property
    #if os(Linux)
        public import Byte
        public import Test

        extension Test.Differential.Libcrypto {
            @safe public struct HMAC {
                private let code: Code
                private let message: OpaquePointer

                public init(_ algorithm: Algorithm) throws(Test.Differential.Libcrypto.Error) {
                    let library = try Test.Differential.Loaded(Test.Differential.Libcrypto.name)
                    // SAFETY: the type is the declaration of HMAC in hmac.h of libcrypto 3.
                    unsafe self.code = try unsafe library.function("HMAC", as: Code.self)
                    unsafe self.message = try unsafe Test.Differential.Libcrypto.message(algorithm, in: library)
                }
            }
        }

        extension Test.Differential.Libcrypto.HMAC {
            private typealias Code =
                @convention(c) (
                    OpaquePointer?, UnsafeRawPointer?, CInt, UnsafeRawPointer?, Int,
                    UnsafeMutablePointer<UInt8>?, UnsafeMutablePointer<UInt32>?
                ) -> UnsafeMutablePointer<UInt8>?

            public func callAsFunction(_ input: [Byte], key: [Byte]) throws(Test.Differential.Libcrypto.Error) -> [Byte] {
                var output = [UInt8](repeating: 0, count: 64)
                var count: UInt32 = 0
                let answered = key.withUnsafeBytes { secret in
                    input.withUnsafeBytes { text in
                        output.withUnsafeMutableBufferPointer { result in
                            unsafe code(message, secret.baseAddress, CInt(secret.count), text.baseAddress, text.count, result.baseAddress, &count) != nil
                        }
                    }
                }
                guard answered else { throw .failed }
                return output.prefix(Int(count)).map { Byte(bitPattern: $0) }
            }
        }
    #endif
#endif
