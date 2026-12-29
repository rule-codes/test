#if Differential && Property
    #if os(Linux)
        internal import Test

        extension Test.Differential.Libcrypto.ECDSA {
            @safe struct Signatures {
                let make: Make
                let release: Release
                let set: Set
                let parts: Parts
                let sign: Sign
                let signGiven: Given
                let verify: Verify

                init(_ library: Test.Differential.Loaded) throws(Test.Differential.Libcrypto.Error) {
                    // SAFETY: each type is the declaration of its function in ecdsa.h of libcrypto 3.
                    unsafe self.make = try unsafe library.function("ECDSA_SIG_new", as: Make.self)
                    unsafe self.release = try unsafe library.function("ECDSA_SIG_free", as: Release.self)
                    unsafe self.set = try unsafe library.function("ECDSA_SIG_set0", as: Set.self)
                    unsafe self.parts = try unsafe library.function("ECDSA_SIG_get0", as: Parts.self)
                    unsafe self.sign = try unsafe library.function("ECDSA_do_sign", as: Sign.self)
                    unsafe self.signGiven = try unsafe library.function("ECDSA_do_sign_ex", as: Given.self)
                    unsafe self.verify = try unsafe library.function("ECDSA_do_verify", as: Verify.self)
                }
            }
        }

        extension Test.Differential.Libcrypto.ECDSA.Signatures {
            typealias Make = @convention(c) () -> OpaquePointer?

            typealias Release = @convention(c) (OpaquePointer?) -> Void

            typealias Set = @convention(c) (OpaquePointer?, OpaquePointer?, OpaquePointer?) -> CInt

            typealias Parts =
                @convention(c) (OpaquePointer?, UnsafeMutableRawPointer?, UnsafeMutableRawPointer?) -> Void

            typealias Sign = @convention(c) (UnsafeRawPointer?, CInt, OpaquePointer?) -> OpaquePointer?

            typealias Given =
                @convention(c) (UnsafeRawPointer?, CInt, OpaquePointer?, OpaquePointer?, OpaquePointer?) -> OpaquePointer?

            typealias Verify = @convention(c) (UnsafeRawPointer?, CInt, OpaquePointer?, OpaquePointer?) -> CInt
        }
    #endif
#endif
