#if Differential && Property
    #if os(Linux)
        public import Test

        extension Test.Differential.Libcrypto.Cipher {
            public enum Name: Swift.String, CaseIterable, Sendable {
                case aes128ECB = "aes_128_ecb"
                case aes192ECB = "aes_192_ecb"
                case aes256ECB = "aes_256_ecb"
                case aes128GCM = "aes_128_gcm"
                case aes192GCM = "aes_192_gcm"
                case aes256GCM = "aes_256_gcm"
                case chaCha20Poly1305 = "chacha20_poly1305"
            }
        }

        extension Test.Differential.Libcrypto.Cipher.Name {
            var symbol: Swift.String { "EVP_\(rawValue)" }
        }
    #endif
#endif
