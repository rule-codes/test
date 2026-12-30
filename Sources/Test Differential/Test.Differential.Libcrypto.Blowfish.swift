#if Differential && Property
    #if os(Linux)
        public import Byte
        public import Test

        extension Test.Differential.Libcrypto {
            @safe public struct Blowfish {
                private let schedule: Schedule
                private let block: Block

                public init() throws(Test.Differential.Libcrypto.Error) {
                    let library = try Test.Differential.Loaded(Test.Differential.Libcrypto.name)
                    // SAFETY: the two types are the declarations of blowfish.h, a BF_KEY taken as raw memory.
                    unsafe self.schedule = try unsafe library.function("BF_set_key", as: Schedule.self)
                    unsafe self.block = try unsafe library.function("BF_ecb_encrypt", as: Block.self)
                }
            }
        }

        extension Test.Differential.Libcrypto.Blowfish {
            private typealias Schedule = @convention(c) (UnsafeMutableRawPointer?, CInt, UnsafePointer<UInt8>?) -> Void

            private typealias Block =
                @convention(c) (UnsafePointer<UInt8>?, UnsafeMutablePointer<UInt8>?, UnsafeMutableRawPointer?, CInt) -> Void

            public func encrypted(_ input: [Byte], key: [Byte]) throws(Test.Differential.Libcrypto.Error) -> [Byte] {
                try run(input, key: key, direction: 1)
            }

            public func decrypted(_ input: [Byte], key: [Byte]) throws(Test.Differential.Libcrypto.Error) -> [Byte] {
                try run(input, key: key, direction: 0)
            }

            private func run(_ input: [Byte], key: [Byte], direction: CInt) throws(Test.Differential.Libcrypto.Error) -> [Byte] {
                guard input.count == 8, (1...72).contains(key.count) else { throw .failed }
                var words = [UInt32](repeating: 0, count: 1042)
                var output = [UInt8](repeating: 0, count: 8)
                words.withUnsafeMutableBytes { state in
                    key.withUnsafeBytes { bytes in
                        unsafe schedule(state.baseAddress, CInt(bytes.count), bytes.baseAddress?.assumingMemoryBound(to: UInt8.self))
                    }
                    input.withUnsafeBytes { bytes in
                        output.withUnsafeMutableBufferPointer { result in
                            unsafe block(
                                bytes.baseAddress?.assumingMemoryBound(to: UInt8.self),
                                result.baseAddress,
                                state.baseAddress,
                                direction
                            )
                        }
                    }
                }
                return output.map { Byte(bitPattern: $0) }
            }
        }

        extension Test.Differential.Libcrypto.Blowfish: Swift.Sendable {}
    #endif
#endif
