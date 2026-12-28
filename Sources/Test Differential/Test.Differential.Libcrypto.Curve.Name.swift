#if Differential && Property
    #if os(Linux)
        public import Test

        extension Test.Differential.Libcrypto.Curve {
            public enum Name: CaseIterable, Sendable {
                case p256
                case p384
            }
        }

        extension Test.Differential.Libcrypto.Curve.Name {
            var identifier: CInt {
                switch self {
                case .p256: 415
                case .p384: 715
                }
            }

            public var length: Int {
                switch self {
                case .p256: 32
                case .p384: 48
                }
            }
        }
    #endif
#endif
