#if Differential && Property
    #if os(Linux)
        public import Byte
        public import Test

        extension Test.Differential.Libcrypto {
            @safe public struct Cipher {
                private let cipher: OpaquePointer
                private let create: Create
                private let release: Release
                private let initialize: Initialize
                private let control: Control
                private let pad: Padding
                private let update: Update
                private let finish: Finish

                public init(_ name: Name) throws(Test.Differential.Libcrypto.Error) {
                    let library = try Test.Differential.Loaded(Test.Differential.Libcrypto.name)
                    // SAFETY: each type is the declaration of its function in evp.h of libcrypto 3.
                    unsafe self.create = try unsafe library.function("EVP_CIPHER_CTX_new", as: Create.self)
                    unsafe self.release = try unsafe library.function("EVP_CIPHER_CTX_free", as: Release.self)
                    unsafe self.initialize = try unsafe library.function("EVP_CipherInit_ex", as: Initialize.self)
                    unsafe self.control = try unsafe library.function("EVP_CIPHER_CTX_ctrl", as: Control.self)
                    unsafe self.pad = try unsafe library.function("EVP_CIPHER_CTX_set_padding", as: Padding.self)
                    unsafe self.update = try unsafe library.function("EVP_CipherUpdate", as: Update.self)
                    unsafe self.finish = try unsafe library.function("EVP_CipherFinal_ex", as: Finish.self)
                    let named = try unsafe library.function(name.symbol, as: Named.self)
                    guard let found = unsafe named() else { throw .unsupported(name) }
                    unsafe self.cipher = found
                }
            }
        }

        extension Test.Differential.Libcrypto.Cipher {
            private static var setNonceLength: CInt { 0x9 }

            private static var getTag: CInt { 0x10 }

            private static var setTag: CInt { 0x11 }

            public func encrypt(_ blocks: [Byte], key: [Byte]) throws(Test.Differential.Libcrypto.Error) -> [Byte] {
                try unmoded(blocks, key: key, direction: 1)
            }

            public func decrypt(_ blocks: [Byte], key: [Byte]) throws(Test.Differential.Libcrypto.Error) -> [Byte] {
                try unmoded(blocks, key: key, direction: 0)
            }

            private func unmoded(
                _ blocks: [Byte],
                key: [Byte],
                direction: CInt
            ) throws(Test.Differential.Libcrypto.Error) -> [Byte] {
                guard let context = unsafe create() else { throw .failed }
                defer { unsafe release(context) }
                try unsafe start(context, key: key, nonce: nil, direction: direction)
                guard unsafe pad(context, 0) == 1 else { throw .failed }
                return try unsafe pass(context, blocks)
            }

            public func seal(
                _ plaintext: [Byte],
                key: [Byte],
                nonce: [Byte],
                associated: [Byte]
            ) throws(Test.Differential.Libcrypto.Error) -> (text: [Byte], tag: [Byte]) {
                guard let context = unsafe create() else { throw .failed }
                defer { unsafe release(context) }
                try unsafe start(context, key: key, nonce: nonce, direction: 1)
                try unsafe authenticate(context, associated)
                let text = try unsafe pass(context, plaintext)
                var tag = [UInt8](repeating: 0, count: 16)
                let status = tag.withUnsafeMutableBytes { buffer in
                    unsafe control(context, Self.getTag, CInt(buffer.count), buffer.baseAddress)
                }
                guard status == 1 else { throw .failed }
                return (text, tag.map { Byte(bitPattern: $0) })
            }

            public func open(
                _ text: [Byte],
                tag: [Byte],
                key: [Byte],
                nonce: [Byte],
                associated: [Byte]
            ) throws(Test.Differential.Libcrypto.Error) -> [Byte]? {
                guard let context = unsafe create() else { throw .failed }
                defer { unsafe release(context) }
                try unsafe start(context, key: key, nonce: nonce, direction: 0)
                try unsafe authenticate(context, associated)
                var expected = tag.map(\.bitPattern)
                let status = expected.withUnsafeMutableBytes { buffer in
                    unsafe control(context, Self.setTag, CInt(buffer.count), buffer.baseAddress)
                }
                guard status == 1 else { throw .failed }
                do throws(Test.Differential.Libcrypto.Error) {
                    return try unsafe pass(context, text)
                } catch {
                    return nil
                }
            }

            private func start(
                _ context: OpaquePointer,
                key: [Byte],
                nonce: [Byte]?,
                direction: CInt
            ) throws(Test.Differential.Libcrypto.Error) {
                guard unsafe initialize(context, cipher, nil, nil, nil, direction) == 1 else { throw .failed }
                if let nonce {
                    guard unsafe control(context, Self.setNonceLength, CInt(nonce.count), nil) == 1 else { throw .failed }
                }
                let key = key.map(\.bitPattern)
                let vector = nonce?.map(\.bitPattern) ?? []
                let status = key.withUnsafeBufferPointer { key in
                    vector.withUnsafeBufferPointer { vector in
                        unsafe initialize(context, nil, nil, key.baseAddress, vector.baseAddress, direction)
                    }
                }
                guard status == 1 else { throw .failed }
            }

            private func authenticate(
                _ context: OpaquePointer,
                _ associated: [Byte]
            ) throws(Test.Differential.Libcrypto.Error) {
                guard !associated.isEmpty else { return }
                let input = associated.map(\.bitPattern)
                var count: Int32 = 0
                let status = input.withUnsafeBufferPointer { input in
                    unsafe update(context, nil, &count, input.baseAddress, CInt(input.count))
                }
                guard status == 1 else { throw .failed }
            }

            private func pass(
                _ context: OpaquePointer,
                _ input: [Byte]
            ) throws(Test.Differential.Libcrypto.Error) -> [Byte] {
                let input = input.map(\.bitPattern)
                var output = [UInt8](repeating: 0, count: input.count + 32)
                var count: Int32 = 0
                var last: Int32 = 0
                let status = output.withUnsafeMutableBufferPointer { result -> CInt in
                    guard let base = result.baseAddress else { return 0 }
                    if !input.isEmpty {
                        let passed = input.withUnsafeBufferPointer { bytes in
                            unsafe update(context, base, &count, bytes.baseAddress, CInt(bytes.count))
                        }
                        guard passed == 1 else { return 0 }
                    }
                    return unsafe finish(context, base + Int(count), &last)
                }
                guard status == 1 else { throw .failed }
                return output.prefix(Int(count + last)).map { Byte(bitPattern: $0) }
            }
        }

        extension Test.Differential.Libcrypto.Cipher {
            private typealias Named = @convention(c) () -> OpaquePointer?

            private typealias Create = @convention(c) () -> OpaquePointer?

            private typealias Release = @convention(c) (OpaquePointer?) -> Void

            private typealias Initialize =
                @convention(c) (
                    OpaquePointer?, OpaquePointer?, OpaquePointer?, UnsafePointer<UInt8>?, UnsafePointer<UInt8>?, CInt
                ) -> CInt

            private typealias Control = @convention(c) (OpaquePointer?, CInt, CInt, UnsafeMutableRawPointer?) -> CInt

            private typealias Padding = @convention(c) (OpaquePointer?, CInt) -> CInt

            private typealias Update =
                @convention(c) (OpaquePointer?, UnsafeMutablePointer<UInt8>?, UnsafeMutablePointer<Int32>?, UnsafePointer<UInt8>?, CInt) -> CInt

            private typealias Finish = @convention(c) (OpaquePointer?, UnsafeMutablePointer<UInt8>?, UnsafeMutablePointer<Int32>?) -> CInt
        }
    #endif
#endif
