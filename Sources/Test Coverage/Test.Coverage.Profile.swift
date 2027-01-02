#if Coverage || Mutation
    public import Byte
    public import Test

    extension Test.Coverage {
        public struct Profile: Sendable {
            public let bytes: [Byte]
        }
    }

    extension Test.Coverage.Profile {
        public static let limit: Swift.UInt64 = 1 << 56

        private static let magic: Swift.UInt64 = 0xff6c_7072_6f66_7281
        private static let version: Swift.UInt64 = 10
        private static let header = 128
        private static let record = 64

        public init?(capping raw: [Byte]) {
            func word(_ bytes: Swift.ArraySlice<Byte>) -> Swift.UInt64 { bytes.prefix(8).reversed().reduce(0) { $0 << 8 | Swift.UInt64($1.bitPattern) } }
            func size(_ bytes: Swift.ArraySlice<Byte>) -> Swift.Int? { Swift.Int(exactly: word(bytes)).flatMap { $0 <= raw.count ? $0 : nil } }
            guard raw.count >= Self.header, word(raw[...]) == Self.magic, word(raw.dropFirst(8)) & 0xffff_ffff == Self.version,
                let identifiers = size(raw.dropFirst(16)), let records = size(raw.dropFirst(24)), let padding = size(raw.dropFirst(32)),
                let count = size(raw.dropFirst(40))
            else { return nil }
            let start = Swift.max(Self.header &+ identifiers &+ records &* Self.record &+ padding, 0)
            let length = Swift.max(count &* 8, 0)
            guard start &+ length <= raw.count else { return nil }
            let limit = Swift.ArraySlice((0..<8).map { Byte(bitPattern: Swift.UInt8(truncatingIfNeeded: Self.limit >> (8 &* $0))) })
            var capped = Swift.Array(raw.prefix(start))
            capped.reserveCapacity(raw.count)
            var counters = raw.dropFirst(start).prefix(length)
            while !counters.isEmpty {
                capped.append(contentsOf: word(counters) > Self.limit ? limit : counters.prefix(8))
                counters = counters.dropFirst(8)
            }
            capped.append(contentsOf: raw.dropFirst(start).dropFirst(length))
            self.init(bytes: capped)
        }
    }

    extension Test.Coverage.Profile: Swift.Equatable {}
    extension Test.Coverage.Profile: Swift.Hashable {}
#endif
