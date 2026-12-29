#if Differential && Property
    #if os(Linux)
        internal import Byte
        internal import Test

        extension Test.Differential.Libcrypto {
            @safe struct Number {
                private let read: Read
                private let write: Write
                private let width: Width
                private let releaseNumber: Release

                init(_ library: Test.Differential.Loaded) throws(Test.Differential.Libcrypto.Error) {
                    // SAFETY: each type is the declaration of its function in bn.h of libcrypto 3.
                    unsafe self.read = try unsafe library.function("BN_bin2bn", as: Read.self)
                    unsafe self.write = try unsafe library.function("BN_bn2binpad", as: Write.self)
                    unsafe self.width = try unsafe library.function("BN_num_bits", as: Width.self)
                    unsafe self.releaseNumber = try unsafe library.function("BN_free", as: Release.self)
                }
            }
        }

        extension Test.Differential.Libcrypto.Number {
            private typealias Read = @convention(c) (UnsafePointer<UInt8>?, CInt, OpaquePointer?) -> OpaquePointer?

            private typealias Write = @convention(c) (OpaquePointer?, UnsafeMutablePointer<UInt8>?, CInt) -> CInt

            private typealias Width = @convention(c) (OpaquePointer?) -> CInt

            private typealias Release = @convention(c) (OpaquePointer?) -> Void

            func made(_ bytes: [Byte]) throws(Test.Differential.Libcrypto.Error) -> OpaquePointer {
                let made = bytes.withUnsafeBytes { buffer in
                    unsafe read(buffer.baseAddress?.assumingMemoryBound(to: UInt8.self), CInt(buffer.count), nil)
                }
                guard let made = unsafe made else { throw .failed }
                return unsafe made
            }

            func bytes(_ value: OpaquePointer?, count: Int? = nil) throws(Test.Differential.Libcrypto.Error) -> [Byte] {
                guard let value = unsafe value else { throw .failed }
                let wanted = count ?? Int((unsafe width(value) + 7) / 8)
                var output = [UInt8](repeating: 0, count: wanted)
                let written = output.withUnsafeMutableBufferPointer { result in
                    unsafe write(value, result.baseAddress, CInt(result.count))
                }
                guard written == CInt(wanted) else { throw .failed }
                return output.map { Byte(bitPattern: $0) }
            }

            func release(_ value: OpaquePointer?) {
                unsafe releaseNumber(value)
            }
        }
    #endif
#endif
