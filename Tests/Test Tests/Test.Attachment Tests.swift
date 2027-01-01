import Byte
import Foundation
import IETF_RFC_6838
import Standard_Library_Extensions_Test_Support
import Test
import Testing

private typealias SUT = Test::Test

extension Test::Test.Attachment {
    @Suite struct `Attachment Tests` {
        @Suite struct Unit {}
    }
}

extension Test::Test.Attachment.`Attachment Tests`.Unit {

    @Test func `init from bytes stores name and bytes`() {
        let attachment = SUT.Attachment(name: "diff.bin", bytes: ([0x48, 0x49] as [UInt8]).map(Byte.init(bitPattern:)))
        #expect(attachment.name == "diff.bin")
        #expect(attachment.bytes == ([0x48, 0x49] as [UInt8]).map(Byte.init(bitPattern:)))
    }

    @Test func `init from bytes stores content type`() throws {
        let attachment = SUT.Attachment(
            name: "img.png",
            bytes: ([0x89, 0x50] as [UInt8]).map(Byte.init(bitPattern:)),
            contentType: try IETF.RFC.`6838`.MediaType("image/png")
        )
        #expect(attachment.contentType?.description == "image/png")
    }

    @Test func `init from bytes defaults content type to nil`() {
        let attachment = SUT.Attachment(name: "data.bin", bytes: [] as [Byte])
        #expect(attachment.contentType == nil)
    }

    @Test func `init from string encodes as UTF-8`() {
        let attachment = SUT.Attachment(name: "msg.txt", string: "hello")
        #expect(attachment.bytes == "hello".utf8.map(Byte.init(bitPattern:)))
    }

    @Test func `init from string sets text content type`() {
        let attachment = SUT.Attachment(name: "msg.txt", string: "hello")
        #expect(attachment.contentType?.description == "text/plain")
    }

    @Test func `collector starts empty`() {
        let collector = SUT.Attachment.Collector()
        #expect(collector.isEmpty)
        #expect(collector.drain().isEmpty)
    }

    @Test func `collector record and drain returns attachment`() {
        let collector = SUT.Attachment.Collector()
        collector.record(.init(name: "a.txt", string: "hello"))

        #expect(!collector.isEmpty)

        let drained = collector.drain()
        #expect(drained.count == 1)
        #expect(drained[0].name == "a.txt")
        #expect(collector.isEmpty)
    }

    @Test func `collector drain clears storage`() {
        let collector = SUT.Attachment.Collector()
        collector.record(.init(name: "a.txt", string: "data"))

        let first = collector.drain()
        #expect(first.count == 1)

        let second = collector.drain()
        #expect(second.isEmpty)
    }

    @Test func `collector accumulates multiple attachments in order`() {
        let collector = SUT.Attachment.Collector()
        collector.record(.init(name: "first.txt", string: "1"))
        collector.record(.init(name: "second.txt", string: "2"))
        collector.record(.init(name: "third.txt", string: "3"))

        let drained = collector.drain()
        #expect(drained.count == 3)
        #expect(drained[0].name == "first.txt")
        #expect(drained[1].name == "second.txt")
        #expect(drained[2].name == "third.txt")
    }
}

extension Test::Test.Attachment.`Attachment Tests`.Unit {

    @Test func `an attachment survives a JSON round trip, with and without a content type`() throws {
        for original in [
            SUT.Attachment(name: "msg.txt", string: "h\u{E9}llo"),
            SUT.Attachment(name: "data.bin", bytes: ([0x00, 0xFF] as [UInt8]).map(Byte.init(bitPattern:))),
        ] {
            let decoded = try JSONDecoder().decode(SUT.Attachment.self, from: JSONEncoder().encode(original))
            #expect(decoded == original)
        }
    }
}

extension Test::Test.Attachment.`Attachment Tests`.Unit {
    @Test(.hang) func `an observer sees each attachment as it is recorded, and the collector keeps it`() async {
        await confirmation { seen in
            let collector = SUT.Attachment.Collector { attachment in
                #expect(attachment.name == "a.txt")
                seen()
            }
            collector.record(.init(name: "a.txt", string: "hello"))
            #expect(collector.drain().map(\.name) == ["a.txt"])
        }
    }
}
