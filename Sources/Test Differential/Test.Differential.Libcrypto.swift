#if Differential && Property
    #if os(Linux)
        public import Byte
        internal import POSIX_Loader
        public import Test

        extension Test.Differential.Libcrypto {
            private typealias Digest =
                @convention(c) (
                    UnsafeRawPointer?, Int, UnsafeMutablePointer<UInt8>?, UnsafeMutablePointer<UInt32>?,
                    OpaquePointer?, OpaquePointer?
                ) -> CInt

            private typealias Named = @convention(c) () -> OpaquePointer?
        }

        extension Test.Differential {
            @safe public struct Libcrypto {
                private let digest: Digest

                private let algorithm: OpaquePointer

                public init(_ algorithm: Algorithm) throws(Error) {
                    let library = try unsafe Self.open()
                    let digest = try unsafe Self.symbol("EVP_Digest", in: library)
                    let named = try unsafe Self.symbol(algorithm.symbol, in: library)
                    // SAFETY: EVP_Digest has the signature of Digest in every release of libcrypto since 1.1.0.
                    unsafe self.digest = unsafe unsafeBitCast(digest, to: Digest.self)
                    // SAFETY: each EVP_<name> takes nothing and answers a pointer to a static EVP_MD.
                    let message = unsafe unsafeBitCast(named, to: Named.self)
                    guard let found = unsafe message() else { throw .unavailable(algorithm) }
                    unsafe self.algorithm = found
                }
            }
        }

        extension Test.Differential.Libcrypto {
            private static func open() throws(Error) -> Loader.Library.Handle {
                let opened: Loader.Library.Handle? = "libcrypto.so.3".withCString { name in
                    do throws(Loader.Error) {
                        return unsafe Optional(try unsafe POSIX.Loader.Library.open(path: name))
                    } catch {
                        return nil
                    }
                }
                guard let opened = unsafe opened else { throw .missing }
                return unsafe opened
            }

            private static func symbol(
                _ name: Swift.String,
                in library: Loader.Library.Handle
            ) throws(Error) -> UnsafeRawPointer {
                let found: UnsafeRawPointer? = name.withCString { pointer in
                    do throws(Loader.Error) {
                        return try unsafe ISO.`9945`.Loader.Symbol.lookup(name: pointer, handle: library.address)
                    } catch {
                        return nil
                    }
                }
                guard let found = unsafe found else { throw .symbol(name) }
                return unsafe found
            }

            public func callAsFunction(_ input: [Byte]) throws(Error) -> [Byte] {
                var output = [UInt8](repeating: 0, count: 64)
                var count: UInt32 = 0
                let status = input.withUnsafeBytes { bytes in
                    output.withUnsafeMutableBufferPointer { result in
                        unsafe digest(bytes.baseAddress, bytes.count, result.baseAddress, &count, algorithm, nil)
                    }
                }
                guard status == 1 else { throw .failed }
                return output.prefix(Int(count)).map { Byte(bitPattern: $0) }
            }
        }
    #endif
#endif
