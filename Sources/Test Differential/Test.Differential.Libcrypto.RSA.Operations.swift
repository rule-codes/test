#if Differential && Property
    #if os(Linux)
        internal import Test

        extension Test.Differential.Libcrypto.RSA {
            @safe struct Operations {
                let make: Make
                let release: Release
                let hold: Hold
                let context: Context
                let releaseContext: Release
                let signStart: Start
                let verifyStart: Start
                let setPadding: Choose
                let setSalt: Choose
                let setDigest: Digest
                let sign: Sign
                let verify: Verify

                init(_ library: Test.Differential.Loaded) throws(Test.Differential.Libcrypto.Error) {
                    // SAFETY: each type is the declaration of its function in evp.h or rsa.h of libcrypto 3.
                    unsafe self.make = try unsafe library.function("EVP_PKEY_new", as: Make.self)
                    unsafe self.release = try unsafe library.function("EVP_PKEY_free", as: Release.self)
                    unsafe self.hold = try unsafe library.function("EVP_PKEY_set1_RSA", as: Hold.self)
                    unsafe self.context = try unsafe library.function("EVP_PKEY_CTX_new", as: Context.self)
                    unsafe self.releaseContext = try unsafe library.function("EVP_PKEY_CTX_free", as: Release.self)
                    unsafe self.signStart = try unsafe library.function("EVP_PKEY_sign_init", as: Start.self)
                    unsafe self.verifyStart = try unsafe library.function("EVP_PKEY_verify_init", as: Start.self)
                    unsafe self.setPadding = try unsafe library.function("EVP_PKEY_CTX_set_rsa_padding", as: Choose.self)
                    unsafe self.setSalt = try unsafe library.function("EVP_PKEY_CTX_set_rsa_pss_saltlen", as: Choose.self)
                    unsafe self.setDigest = try unsafe library.function("EVP_PKEY_CTX_set_signature_md", as: Digest.self)
                    unsafe self.sign = try unsafe library.function("EVP_PKEY_sign", as: Sign.self)
                    unsafe self.verify = try unsafe library.function("EVP_PKEY_verify", as: Verify.self)
                }
            }
        }

        extension Test.Differential.Libcrypto.RSA.Operations {
            typealias Make = @convention(c) () -> OpaquePointer?

            typealias Release = @convention(c) (OpaquePointer?) -> Void

            typealias Hold = @convention(c) (OpaquePointer?, OpaquePointer?) -> CInt

            typealias Context = @convention(c) (OpaquePointer?, OpaquePointer?) -> OpaquePointer?

            typealias Start = @convention(c) (OpaquePointer?) -> CInt

            typealias Choose = @convention(c) (OpaquePointer?, CInt) -> CInt

            typealias Digest = @convention(c) (OpaquePointer?, OpaquePointer?) -> CInt

            typealias Sign =
                @convention(c) (OpaquePointer?, UnsafeMutablePointer<UInt8>?, UnsafeMutablePointer<Int>?, UnsafeRawPointer?, Int) -> CInt

            typealias Verify = @convention(c) (OpaquePointer?, UnsafeRawPointer?, Int, UnsafeRawPointer?, Int) -> CInt
        }
    #endif
#endif
