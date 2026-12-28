#if Differential && Property
    #if os(Linux)
        public import Test

        extension Test.Differential.Libcrypto {
            public enum Error: Swift.Error, Hashable {
                case missing
                case symbol(Swift.String)
                case unavailable(Algorithm)
                case unsupported(Cipher.Name)
                case failed
            }
        }
    #endif
#endif
