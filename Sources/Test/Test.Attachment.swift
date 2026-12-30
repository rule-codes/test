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

        private struct Coded: Codable {
            let name: Swift::String
            let bytes: [UInt8]
            let contentType: IETF.RFC.`6838`.MediaType?
        }

        public init(from decoder: any Swift::Decoder) throws {
            let coded = try Coded(from: decoder)
            self.init(name: coded.name, bytes: coded.bytes, contentType: coded.contentType)
        }

        public func encode(to encoder: any Swift::Encoder) throws {
            try Coded(name: name, bytes: bytes.map { $0.bitPattern }, contentType: contentType).encode(to: encoder)
        }
    }
#endif

extension Test.Attachment: Swift.Equatable {}
extension Test.Attachment: Swift.Hashable {}
