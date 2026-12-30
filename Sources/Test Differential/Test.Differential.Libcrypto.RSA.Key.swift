#if Differential && Property
    #if os(Linux)
        public import Byte
        public import Test

        extension Test.Differential.Libcrypto.RSA {
            public struct Key {
                public let modulus: [Byte]
                public let exponent: Exponent
                public let prime1: [Byte]
                public let prime2: [Byte]
                public let exponent1: [Byte]
                public let exponent2: [Byte]
                public let coefficient: [Byte]
                let handle: Handle
            }
        }
    #endif
#endif
