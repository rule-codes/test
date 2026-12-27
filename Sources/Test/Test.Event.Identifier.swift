extension Test.Event {

    @frozen public struct Identifier: Hashable {

        public let high: UInt64

        public let low: UInt64

        public init(high: UInt64, low: UInt64) {
            self.high = high
            self.low = low
        }
    }
}

extension Test.Event.Identifier {

    public static func random() -> Self {
        var generator = SystemRandomNumberGenerator()
        return random(using: &generator)
    }

    public static func random<Generator: RandomNumberGenerator>(using generator: inout Generator) -> Self {
        let high = (generator.next() & 0xFFFF_FFFF_FFFF_0FFF) | 0x0000_0000_0000_4000
        let low = (generator.next() & 0x3FFF_FFFF_FFFF_FFFF) | 0x8000_0000_0000_0000
        return Self(high: high, low: low)
    }
}

extension Test.Event.Identifier: CustomStringConvertible {

    public var description: Swift::String {
        var result = Swift::String()
        result.reserveCapacity(36)
        var index = 0
        for word in [high, low] {
            var shift = 60
            while shift >= 0 {
                if index == 8 || index == 12 || index == 16 || index == 20 {
                    result.append("-")
                }
                let nibble = UInt8(truncatingIfNeeded: (word >> UInt64(shift)) & 0xF)
                result.unicodeScalars.append(Unicode.Scalar(nibble < 10 ? UInt8(48) &+ nibble : UInt8(87) &+ nibble))
                index += 1
                shift -= 4
            }
        }
        return result
    }
}

#if !hasFeature(Embedded)
    extension Test.Event.Identifier: Codable {}
#endif
