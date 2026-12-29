#if Differential && Property
    #if os(Linux)
        internal import Test

        extension Test.Differential.Libcrypto.RSA {
            @safe final class Handle {
                let address: OpaquePointer
                private let release: Operations.Release

                init(_ address: OpaquePointer, release: Operations.Release) {
                    unsafe self.address = unsafe address
                    unsafe self.release = unsafe release
                }

                deinit {
                    unsafe release(address)
                }
            }
        }
    #endif
#endif
