public import Byte
public import Carrier
public import IETF_RFC_6838

extension Test {

    @frozen public struct Attachment {

        public let name: Swift::String

        public let bytes: [Byte]

        public let contentType: IETF.RFC.`6838`.MediaType?

        public init<Bytes: Swift::Sequence>(
            name: Swift::String,
            bytes: Bytes,
            contentType: IETF.RFC.`6838`.MediaType? = nil
        ) where Bytes.Element: Carrier.`Protocol`, Bytes.Element.Underlying == UInt8 {
            self.name = name
            self.bytes = Swift::Array(bytes.lazy.map { Byte(bitPattern: $0.underlying) })
            self.contentType = contentType
        }

        public init(name: Swift::String, string: Swift::String) {
            self.name = name
            self.bytes = string.utf8.map(Byte.init(bitPattern:))
            self.contentType = IETF.RFC.`6838`.MediaType(
                type: .init(__unchecked: (), rawValue: "text"),
                subtype: .init(__unchecked: (), rawValue: "plain")
            )
        }
    }
}

#if !hasFeature(Embedded)
    extension Test.Attachment: Codable {

        private enum CodingKeys: Swift::String, Swift::CodingKey {
            case name, bytes, contentType
        }

        public init(from decoder: any Swift::Decoder) throws {
            let container = try decoder.container(keyedBy: CodingKeys.self)
            self.name = try container.decode(Swift::String.self, forKey: .name)
            let raw = try container.decode([UInt8].self, forKey: .bytes)
            self.bytes = raw.map(Byte.init(bitPattern:))
            self.contentType = try container.decodeIfPresent(
                IETF.RFC.`6838`.MediaType.self,
                forKey: .contentType
            )
        }

        public func encode(to encoder: any Swift::Encoder) throws {
            var container = encoder.container(keyedBy: CodingKeys.self)
            try container.encode(name, forKey: .name)
            try container.encode(bytes.map(\.bitPattern), forKey: .bytes)
            try container.encodeIfPresent(contentType, forKey: .contentType)
        }
    }
#endif

extension Test.Attachment: Swift.Equatable {}
extension Test.Attachment: Swift.Hashable {}
