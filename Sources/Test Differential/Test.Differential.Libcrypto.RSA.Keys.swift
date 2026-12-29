#if Differential && Property
    #if os(Linux)
        internal import Test

        extension Test.Differential.Libcrypto.RSA {
            @safe struct Keys {
                let make: Make
                let release: Release
                let generate: Generate
                let parts: Three
                let factors: Two
                let remainders: Three

                init(_ library: Test.Differential.Loaded) throws(Test.Differential.Libcrypto.Error) {
                    // SAFETY: each type is the declaration of its function in rsa.h of libcrypto 3.
                    unsafe self.make = try unsafe library.function("RSA_new", as: Make.self)
                    unsafe self.release = try unsafe library.function("RSA_free", as: Release.self)
                    unsafe self.generate = try unsafe library.function("RSA_generate_key_ex", as: Generate.self)
                    unsafe self.parts = try unsafe library.function("RSA_get0_key", as: Three.self)
                    unsafe self.factors = try unsafe library.function("RSA_get0_factors", as: Two.self)
                    unsafe self.remainders = try unsafe library.function("RSA_get0_crt_params", as: Three.self)
                }
            }
        }

        extension Test.Differential.Libcrypto.RSA.Keys {
            typealias Make = @convention(c) () -> OpaquePointer?

            typealias Release = @convention(c) (OpaquePointer?) -> Void

            typealias Generate = @convention(c) (OpaquePointer?, CInt, OpaquePointer?, OpaquePointer?) -> CInt

            typealias Two =
                @convention(c) (OpaquePointer?, UnsafeMutableRawPointer?, UnsafeMutableRawPointer?) -> Void

            typealias Three =
                @convention(c) (
                    OpaquePointer?, UnsafeMutableRawPointer?, UnsafeMutableRawPointer?,
                    UnsafeMutableRawPointer?
                ) -> Void
        }
    #endif
#endif
