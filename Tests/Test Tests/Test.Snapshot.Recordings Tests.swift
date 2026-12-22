import Test
import Testing

@Suite struct `Test.Snapshot.Recordings Tests` {
    typealias Recordings = Test::Test.Snapshot.Recordings

    let recorded = Recordings(["a": "one\ntwo\nthree", "b": "four"])

    @Test(arguments: Test::Test.Snapshot.Recording.allCases)
    func `equal answers hold and change nothing in every mode`(mode: Test::Test.Snapshot.Recording) {
        #expect(recorded.compare(recorded.texts, recording: mode) == .init(failures: [], kept: recorded))
    }

    @Test func `a changed line fails and is shown, and the recording stays`() {
        let found = recorded.compare(["a": "one\n2\nthree", "b": "four"], recording: .never)
        #expect(found.kept == recorded)
        #expect(found.failures == ["a differs from its recording\n@@ -1,3 +1,3 @@\n one\n-two\n+2\n three"])
    }

    @Test func `an answer without a recording and a recording without an answer fail`() {
        let found = recorded.compare(["a": "one\ntwo\nthree", "c": "five"], recording: .never)
        #expect(found == .init(failures: ["c has no recording", "b is recorded and nothing answers it"], kept: recorded))
    }

    @Test func `recording what is missing adds it and still fails on a change`() {
        let found = recorded.compare(["a": "one", "b": "four", "c": "five"], recording: .missing)
        #expect(found.failures.count == 1)
        #expect(found.kept.texts == ["a": "one\ntwo\nthree", "b": "four", "c": "five"])
    }

    @Test func `recording what failed keeps the change and fails once`() {
        let answers = ["a": "one", "b": "four"]
        let found = recorded.compare(answers, recording: .failed)
        #expect(found.failures.count == 1)
        #expect(found.kept.compare(answers, recording: .never).failures.isEmpty)
    }

    @Test func `recording all keeps every answer and drops what nothing answers`() {
        #expect(recorded.compare(["a": "one", "c": "five"], recording: .all) == .init(failures: [], kept: .init(["a": "one", "c": "five"])))
    }
}
