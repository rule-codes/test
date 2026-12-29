#if Differential && Property
    #if os(Linux)
        internal import Test

        extension Test.Differential.Libcrypto.ECDSA {
            @safe struct Points {
                let make: Make
                let release: Release
                let read: Read
                let multiply: Multiply
                let affine: Affine
                let order: Order
                let reduce: Reduce
                let invert: Invert
                let makeContext: Context
                let releaseContext: Release

                init(_ library: Test.Differential.Loaded) throws(Test.Differential.Libcrypto.Error) {
                    // SAFETY: each type is the declaration of its function in ec.h or bn.h of libcrypto 3.
                    unsafe self.make = try unsafe library.function("EC_POINT_new", as: Make.self)
                    unsafe self.release = try unsafe library.function("EC_POINT_free", as: Release.self)
                    unsafe self.read = try unsafe library.function("EC_POINT_oct2point", as: Read.self)
                    unsafe self.multiply = try unsafe library.function("EC_POINT_mul", as: Multiply.self)
                    unsafe self.affine = try unsafe library.function("EC_POINT_get_affine_coordinates", as: Affine.self)
                    unsafe self.order = try unsafe library.function("EC_GROUP_get0_order", as: Order.self)
                    unsafe self.reduce = try unsafe library.function("BN_nnmod", as: Reduce.self)
                    unsafe self.invert = try unsafe library.function("BN_mod_inverse", as: Invert.self)
                    unsafe self.makeContext = try unsafe library.function("BN_CTX_new", as: Context.self)
                    unsafe self.releaseContext = try unsafe library.function("BN_CTX_free", as: Release.self)
                }
            }
        }

        extension Test.Differential.Libcrypto.ECDSA.Points {
            typealias Make = @convention(c) (OpaquePointer?) -> OpaquePointer?

            typealias Release = @convention(c) (OpaquePointer?) -> Void

            typealias Read =
                @convention(c) (OpaquePointer?, OpaquePointer?, UnsafePointer<UInt8>?, Int, OpaquePointer?) -> CInt

            typealias Multiply =
                @convention(c) (
                    OpaquePointer?, OpaquePointer?, OpaquePointer?, OpaquePointer?, OpaquePointer?, OpaquePointer?
                ) -> CInt

            typealias Affine =
                @convention(c) (OpaquePointer?, OpaquePointer?, OpaquePointer?, OpaquePointer?, OpaquePointer?) -> CInt

            typealias Order = @convention(c) (OpaquePointer?) -> OpaquePointer?

            typealias Reduce = @convention(c) (OpaquePointer?, OpaquePointer?, OpaquePointer?, OpaquePointer?) -> CInt

            typealias Invert =
                @convention(c) (OpaquePointer?, OpaquePointer?, OpaquePointer?, OpaquePointer?) -> OpaquePointer?

            typealias Context = @convention(c) () -> OpaquePointer?
        }
    #endif
#endif
