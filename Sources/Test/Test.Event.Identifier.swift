extension Test.Event {

    @frozen public struct Identifier: Sendable, Hashable {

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
        let digits = Array("0123456789abcdef")
        var result = Swift::String()
        var index = 0
        for word in [high, low] {
            var shift = 60
            while shift >= 0 {
                if index == 8 || index == 12 || index == 16 || index == 20 {
                    result.append("-")
                }
                result.append(digits[Int((word >> UInt64(shift)) & 0xF)])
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
