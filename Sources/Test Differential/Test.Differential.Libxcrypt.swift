#if Differential && Property
    #if os(Linux)
        public import Byte
        public import Test

        extension Test.Differential {
            @safe public struct Libxcrypt {
                private let crypt: Crypt

                public init() throws(Test.Differential.Libcrypto.Error) {
                    let library = try Loaded("libcrypt.so.1")
                    // SAFETY: the type is the declaration of crypt_rn in crypt.h of libxcrypt.
                    unsafe self.crypt = try unsafe library.function("crypt_rn", as: Crypt.self)
                }
            }
        }

        extension Test.Differential.Libxcrypt {
            private typealias Crypt =
                @convention(c) (UnsafeRawPointer?, UnsafeRawPointer?, UnsafeMutableRawPointer?, CInt) -> UnsafeMutableRawPointer?

            public func callAsFunction(_ password: [Byte], setting: Swift.String) throws(Test.Differential.Libcrypto.Error) -> Swift.String {
                var data = [UInt8](repeating: 0, count: 32_768)
                let phrase = password.map { CChar(bitPattern: $0.bitPattern) } + [0]
                let salt = setting.utf8CString
                let answer: Swift.String? = data.withUnsafeMutableBytes { space in
                    phrase.withUnsafeBufferPointer { secret in
                        salt.withUnsafeBufferPointer { stated in
                            guard let text = unsafe crypt(UnsafeRawPointer(secret.baseAddress), UnsafeRawPointer(stated.baseAddress), space.baseAddress, CInt(space.count)) else {
                                return nil
                            }
                            return unsafe Swift.String(cString: text.assumingMemoryBound(to: CChar.self))
                        }
                    }
                }
                guard let answer else { throw .failed }
                return answer
            }
        }

        extension Test.Differential.Libxcrypt: Swift.Sendable {}
    #endif
#endif
