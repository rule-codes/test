public import Byte
public import Carrier
public import IETF_RFC_6838

extension Test {

    @frozen public struct Attachment: Sendable {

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
            do {
                self.contentType = try IETF.RFC.`6838`.MediaType("text/plain")
            } catch {
                self.contentType = nil
            }
        }
    }
}
