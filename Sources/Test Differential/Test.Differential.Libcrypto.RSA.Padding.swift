#if Differential && Property
    #if os(Linux)
        public import Cardinal
        public import Test

        extension Test.Differential.Libcrypto.RSA {
            public enum Padding: Hashable {
                case pkcs1
                case pss(saltLength: Cardinal)
            }
        }

        extension Test.Differential.Libcrypto.RSA.Padding {
            var identifier: CInt {
                switch self {
                case .pkcs1: 1
                case .pss: 6
                }
            }
        }

        extension Test.Differential.Libcrypto.RSA.Padding: Swift.Sendable {}
    #endif
#endif
