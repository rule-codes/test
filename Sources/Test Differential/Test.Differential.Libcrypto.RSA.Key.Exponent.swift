#if Differential && Property
    #if os(Linux)
        public import Byte
        public import Test

        extension Test.Differential.Libcrypto.RSA.Key {
            public struct Exponent {
                public let `public`: [Byte]
                public let `private`: [Byte]
            }
        }

        extension Test.Differential.Libcrypto.RSA.Key.Exponent: Swift.Sendable {}
        extension Test.Differential.Libcrypto.RSA.Key.Exponent: Swift.Equatable {}
        extension Test.Differential.Libcrypto.RSA.Key.Exponent: Swift.Hashable {}
    #endif
#endif
