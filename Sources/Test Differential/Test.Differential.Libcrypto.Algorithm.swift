#if Differential && Property
    #if os(Linux)
        public import Test

        extension Test.Differential.Libcrypto {
            public enum Algorithm: Swift.String, CaseIterable, Sendable {
                case md5
                case sha1
                case sha224
                case sha256
                case sha384
                case sha512
            }
        }

        extension Test.Differential.Libcrypto.Algorithm {
            var symbol: Swift.String { "EVP_\(rawValue)" }
        }
    #endif
#endif
