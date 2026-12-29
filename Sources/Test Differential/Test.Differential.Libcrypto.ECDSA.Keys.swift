#if Differential && Property
    #if os(Linux)
        internal import Test

        extension Test.Differential.Libcrypto.ECDSA {
            @safe struct Keys {
                let named: Named
                let release: Release
                let setSecret: Set
                let setPublic: Set
                let group: Group

                init(_ library: Test.Differential.Loaded) throws(Test.Differential.Libcrypto.Error) {
                    // SAFETY: each type is the declaration of its function in ec.h of libcrypto 3.
                    unsafe self.named = try unsafe library.function("EC_KEY_new_by_curve_name", as: Named.self)
                    unsafe self.release = try unsafe library.function("EC_KEY_free", as: Release.self)
                    unsafe self.setSecret = try unsafe library.function("EC_KEY_set_private_key", as: Set.self)
                    unsafe self.setPublic = try unsafe library.function("EC_KEY_set_public_key", as: Set.self)
                    unsafe self.group = try unsafe library.function("EC_KEY_get0_group", as: Group.self)
                }
            }
        }

        extension Test.Differential.Libcrypto.ECDSA.Keys {
            typealias Named = @convention(c) (CInt) -> OpaquePointer?

            typealias Release = @convention(c) (OpaquePointer?) -> Void

            typealias Set = @convention(c) (OpaquePointer?, OpaquePointer?) -> CInt

            typealias Group = @convention(c) (OpaquePointer?) -> OpaquePointer?
        }
    #endif
#endif
