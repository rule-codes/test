import Foundation
import Test
import Testing

private typealias SUT = Test::Test

extension Test::Test.Snapshot.Recording {
    @Suite struct `Recording Tests` {
        @Suite struct Unit {}
        @Suite struct `Edge Case` {}
    }
}

extension Test::Test.Snapshot.Recording.`Recording Tests`.Unit {
    @Test
    func `allCases has four modes`() {
        #expect(SUT.Snapshot.Recording.allCases.count == 4)
    }

    @Test
    func `rawValues match expected strings`() {
        #expect(SUT.Snapshot.Recording.never.rawValue == "never")
        #expect(SUT.Snapshot.Recording.missing.rawValue == "missing")
        #expect(SUT.Snapshot.Recording.failed.rawValue == "failed")
        #expect(SUT.Snapshot.Recording.all.rawValue == "all")
    }

    @Test
    func `description is non-empty for all cases`() {
        for recording in SUT.Snapshot.Recording.allCases {
            #expect(!recording.description.isEmpty)
        }
    }
}

extension Test::Test.Snapshot.Recording.`Recording Tests`.`Edge Case` {
    @Test
    func `codable round-trip for all cases`() throws {
        for original in SUT.Snapshot.Recording.allCases {
            let data = try JSONEncoder().encode(original)
            let decoded = try JSONDecoder().decode(SUT.Snapshot.Recording.self, from: data)
            #expect(decoded == original)
        }
    }

    @Test
    func `init from rawValue`() {
        #expect(SUT.Snapshot.Recording(rawValue: "never") == .never)
        #expect(SUT.Snapshot.Recording(rawValue: "missing") == .missing)
        #expect(SUT.Snapshot.Recording(rawValue: "invalid") == nil)
    }
}
