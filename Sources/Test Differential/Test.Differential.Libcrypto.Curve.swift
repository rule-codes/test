#if Differential && Property
    #if os(Linux)
        public import Byte
        public import Test

        extension Test.Differential.Libcrypto {
            @safe public struct Curve {
                private let name: Name
                private let group: OpaquePointer
                private let order: Order
                private let number: Number
                private let compare: Compare
                private let zero: Zero
                private let point: Point
                private let read: Read
                private let multiply: Multiply
                private let write: Write
                private let releaseNumber: Release
                private let releasePoint: Release

                public init(_ name: Name) throws(Test.Differential.Libcrypto.Error) {
                    let library = try Test.Differential.Loaded(Test.Differential.Libcrypto.name)
                    self.name = name
                    // SAFETY: each type is the declaration of its function in ec.h or bn.h of libcrypto 3.
                    let named = try unsafe library.function("EC_GROUP_new_by_curve_name", as: Named.self)
                    guard let group = unsafe named(name.identifier) else { throw .failed }
                    unsafe self.group = group
                    unsafe self.order = try unsafe library.function("EC_GROUP_get0_order", as: Order.self)
                    unsafe self.number = try unsafe library.function("BN_bin2bn", as: Number.self)
                    unsafe self.compare = try unsafe library.function("BN_cmp", as: Compare.self)
                    unsafe self.zero = try unsafe library.function("BN_is_zero", as: Zero.self)
                    unsafe self.point = try unsafe library.function("EC_POINT_new", as: Point.self)
                    unsafe self.read = try unsafe library.function("EC_POINT_oct2point", as: Read.self)
                    unsafe self.multiply = try unsafe library.function("EC_POINT_mul", as: Multiply.self)
                    unsafe self.write = try unsafe library.function("EC_POINT_point2oct", as: Write.self)
                    unsafe self.releaseNumber = try unsafe library.function("BN_free", as: Release.self)
                    unsafe self.releasePoint = try unsafe library.function("EC_POINT_free", as: Release.self)
                }
            }
        }

        extension Test.Differential.Libcrypto.Curve {
            private func scalar(_ bytes: [Byte]) throws(Test.Differential.Libcrypto.Error) -> OpaquePointer? {
                let made = bytes.withUnsafeBytes { buffer in
                    unsafe number(buffer.baseAddress?.assumingMemoryBound(to: UInt8.self), CInt(buffer.count), nil)
                }
                guard let made = unsafe made else { throw .failed }
                guard unsafe zero(made) == 0, unsafe compare(made, order(group)) < 0 else {
                    unsafe releaseNumber(made)
                    return nil
                }
                return unsafe made
            }

            private func encoded(_ value: OpaquePointer) throws(Test.Differential.Libcrypto.Error) -> [Byte] {
                var output = [UInt8](repeating: 0, count: 1 + 2 * name.length)
                let written = output.withUnsafeMutableBufferPointer { result in
                    unsafe write(group, value, 4, result.baseAddress, result.count, nil)
                }
                guard written == output.count else { throw .failed }
                return output.map { Byte(bitPattern: $0) }
            }

            public func `public`(of secretKey: [Byte]) throws(Test.Differential.Libcrypto.Error) -> [Byte]? {
                guard let own = try unsafe scalar(secretKey) else { return nil }
                defer { unsafe releaseNumber(own) }
                guard let result = unsafe point(group) else { throw .failed }
                defer { unsafe releasePoint(result) }
                guard unsafe multiply(group, result, own, nil, nil, nil) == 1 else { throw .failed }
                return try unsafe encoded(result)
            }

            public func secret(of secretKey: [Byte], with other: [Byte]) throws(Test.Differential.Libcrypto.Error) -> [Byte]? {
                guard let own = try unsafe scalar(secretKey) else { return nil }
                defer { unsafe releaseNumber(own) }
                guard let peer = unsafe point(group) else { throw .failed }
                defer { unsafe releasePoint(peer) }
                let status = other.withUnsafeBytes { buffer in
                    unsafe read(group, peer, buffer.baseAddress?.assumingMemoryBound(to: UInt8.self), buffer.count, nil)
                }
                guard status == 1 else { return nil }
                guard let result = unsafe point(group) else { throw .failed }
                defer { unsafe releasePoint(result) }
                guard unsafe multiply(group, result, nil, peer, own, nil) == 1 else { throw .failed }
                return Array(try unsafe encoded(result)[1...name.length])
            }
        }

        extension Test.Differential.Libcrypto.Curve {
            private typealias Named = @convention(c) (CInt) -> OpaquePointer?

            private typealias Order = @convention(c) (OpaquePointer?) -> OpaquePointer?

            private typealias Number = @convention(c) (UnsafePointer<UInt8>?, CInt, OpaquePointer?) -> OpaquePointer?

            private typealias Compare = @convention(c) (OpaquePointer?, OpaquePointer?) -> CInt

            private typealias Zero = @convention(c) (OpaquePointer?) -> CInt

            private typealias Point = @convention(c) (OpaquePointer?) -> OpaquePointer?

            private typealias Read =
                @convention(c) (OpaquePointer?, OpaquePointer?, UnsafePointer<UInt8>?, Int, OpaquePointer?) -> CInt

            private typealias Multiply =
                @convention(c) (
                    OpaquePointer?, OpaquePointer?, OpaquePointer?, OpaquePointer?, OpaquePointer?, OpaquePointer?
                ) -> CInt

            private typealias Write =
                @convention(c) (OpaquePointer?, OpaquePointer?, CInt, UnsafeMutablePointer<UInt8>?, Int, OpaquePointer?) -> Int

            private typealias Release = @convention(c) (OpaquePointer?) -> Void
        }
    #endif
#endif
