#if Differential && Property
    #if os(Linux)
        public import Byte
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
                    let library = try Loaded(Self.name)
                    // SAFETY: EVP_Digest has the signature of Digest in every release of libcrypto since 1.1.0.
                    unsafe self.digest = try unsafe library.function("EVP_Digest", as: Digest.self)
                    unsafe self.algorithm = try unsafe Self.message(algorithm, in: library)
                }
            }
        }

        extension Test.Differential.Libcrypto {
            static var name: Swift.String { "libcrypto.so.3" }

            static func message(_ algorithm: Algorithm, in library: Test.Differential.Loaded) throws(Error) -> OpaquePointer {
                // SAFETY: each EVP_<name> takes nothing and answers a pointer to a static EVP_MD.
                let named = try unsafe library.function(algorithm.symbol, as: Named.self)
                guard let found = unsafe named() else { throw .unavailable(algorithm) }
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
