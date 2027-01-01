#if Text
    import Foundation
    import Path
    import Source
    import Synchronization
    internal import Test
    import Standard_Library_Extensions_Test_Support
    import Testing

    @testable import Test_Apple

    typealias NeutralTest = Test::Test

    enum Relation {}

    extension Relation {
        @Suite struct Test {
            @Suite struct Unit {
                @Test func `source locations map without losing coordinates`() throws {
                    let source = Source.Location(fileID: "Module/File.swift", filePath: "/tmp/File.swift", line: 17, column: 9)
                    let apple = try #require(NeutralTest.Apple.source(source))
                    #expect(apple.fileID == source.file.id)
                    #expect(apple.filePath == source.file.path?.string)
                    #expect(apple.line == 17)
                    #expect(apple.column == 9)
                }

                @Test func `a source without a path maps to its file id`() {
                    let source = Source.Location(fileID: "Module/File.swift", filePath: nil, line: 1, column: 1)
                    #expect(NeutralTest.Apple.source(source)?.filePath == "Module/File.swift")
                }

                static let unplaced = [
                    Source.Location(fileID: "Probe/Nowhere.swift", filePath: nil, line: 0, column: 1),
                    Source.Location(fileID: "Probe/Nowhere.swift", filePath: nil, line: 1, column: 0),
                    Source.Location(fileID: "Nowhere.swift", filePath: nil, line: 1, column: 1),
                    Source.Location(fileID: "Probe/Nowhere.swift", filePath: nil, line: Text.Line.Number(.max), column: 1),
                    Source.Location(fileID: "Probe/Nowhere.swift", filePath: nil, line: 1, column: Text.Line.Column(_unchecked: Cardinal(UInt.max))),
                ]

                @Test(arguments: Self.unplaced) func `a source that Swift Testing cannot hold has no Apple location`(_ source: Source.Location) {
                    #expect(NeutralTest.Apple.source(source) == nil)
                }

                @Test func `the first and the last line and column that Swift Testing holds have an Apple location`() throws {
                    let first = try #require(NeutralTest.Apple.source(Source.Location(fileID: "Probe/Edge.swift", filePath: nil, line: 1, column: 1)))
                    #expect(first.line == 1 && first.column == 1)
                    let end = UInt(bitPattern: Int.max)
                    let last = try #require(
                        NeutralTest.Apple.source(
                            Source.Location(
                                fileID: "Probe/Edge.swift",
                                filePath: nil,
                                line: Text.Line.Number(end),
                                column: Text.Line.Column(_unchecked: Cardinal(end))
                            )
                        )
                    )
                    #expect(last.line == .max && last.column == .max)
                }

                @Test(arguments: Self.unplaced) func `an issue at a source that Swift Testing cannot hold names that source in its text`(_ source: Source.Location) {
                    withKnownIssue {
                        NeutralTest.Apple.Recorder().record(NeutralTest.Issue(kind: .unconditional("lost"), sourceLocation: source))
                    } matching: { issue in
                        issue.comments.map(\.rawValue) == ["lost at \(source.file.id):\(source.position)"]
                    }
                }

                @Test func `an issue without text at a source that Swift Testing cannot hold still names that source`() {
                    let source = Source.Location(fileID: "Nowhere.swift", filePath: nil, line: 4, column: 2)
                    withKnownIssue {
                        NeutralTest.Apple.Recorder(source: source).record(NeutralTest.Issue(kind: .unconditional("")))
                    } matching: { issue in
                        issue.comments.map(\.rawValue) == ["at Nowhere.swift:4:2"]
                    }
                }

                @Test func `an attachment is recorded also from a source that Swift Testing cannot hold`() {
                    let recorder = NeutralTest.Apple.Recorder(source: Self.unplaced[0])
                    let neutral = NeutralTest.Attachment(name: "probe.txt", string: "kept")
                    #expect(recorder.attachment(for: neutral).attachableValue == Array("kept".utf8))
                    recorder.record(neutral)
                }

                @Test func `an issue with its own source and context records both on the current Apple test`() {
                    let recorder = NeutralTest.Apple.Recorder()
                    let kind = NeutralTest.Issue.Kind.system("adapter probe")
                    let expected = "\(kind): expected adapter context"
                    let file: Path = "/tmp/Issue.swift"
                    withKnownIssue {
                        recorder.record(
                            NeutralTest.Issue(
                                kind: kind,
                                sourceLocation: Source.Location(fileID: "Probe/Issue.swift", filePath: file, line: 23, column: 5),
                                context: "expected adapter context"
                            )
                        )
                    } matching: { issue in
                        issue.comments.map(\.rawValue) == [expected]
                            && issue.sourceLocation?.fileID == "Probe/Issue.swift"
                            && issue.sourceLocation?.filePath == file.string
                            && issue.sourceLocation?.line == 23
                            && issue.sourceLocation?.column == 5
                    }
                }

                @Test func `an issue without source or context falls back to the recorder source and the bare kind`() {
                    let recorder = NeutralTest.Apple.Recorder(
                        source: Source.Location(fileID: "Probe/Fallback.swift", filePath: "/tmp/Fallback.swift", line: 41, column: 3)
                    )
                    let kind = NeutralTest.Issue.Kind.apiMisused("fallback probe")
                    let expected = "\(kind)"
                    withKnownIssue {
                        recorder.record(NeutralTest.Issue(kind: kind))
                    } matching: { issue in
                        issue.comments.map(\.rawValue) == [expected]
                            && issue.sourceLocation?.fileID == "Probe/Fallback.swift"
                            && issue.sourceLocation?.line == 41
                            && issue.sourceLocation?.column == 3
                    }
                }

                @Test func `two direct recorder constructions fall back to their own call sites`() throws {
                    let (first, firstLine) = (NeutralTest.Apple.Recorder(), #line)
                    let (secondLine, second) = (#line, NeutralTest.Apple.Recorder())
                    let sites = [(first, firstLine, 73), (second, secondLine, 82)]
                    for (recorder, line, column) in sites {
                        let apple = try #require(NeutralTest.Apple.source(recorder.source))
                        #expect(apple.fileID == #fileID)
                        #expect(apple.filePath == #filePath)
                        #expect(apple.line == line)
                        #expect(apple.column == column)
                    }
                    for (recorder, line, column) in sites {
                        withKnownIssue {
                            recorder.record(NeutralTest.Issue(kind: .system("call-site probe")))
                        } matching: { issue in
                            issue.sourceLocation?.fileID == #fileID
                                && issue.sourceLocation?.line == line
                                && issue.sourceLocation?.column == column
                        }
                    }
                }

                @Test func `an unconditional issue reads as its own text, as Swift Testing's own record does`() {
                    let recorder = NeutralTest.Apple.Recorder()
                    #expect(recorder.comment(for: NeutralTest.Issue(kind: .unconditional("plain words")))?.rawValue == "plain words")
                    #expect(
                        recorder.comment(for: NeutralTest.Issue(kind: .unconditional("plain words"), context: "while testing"))?.rawValue
                            == "plain words: while testing"
                    )
                }

                @Test func `an issue with no text records no comment, as Swift Testing's own record does`() {
                    let recorder = NeutralTest.Apple.Recorder()
                    #expect(recorder.comment(for: NeutralTest.Issue(kind: .unconditional(""))) == nil)
                    #expect(
                        recorder.comment(for: NeutralTest.Issue(kind: .unconditional(""), context: "while testing"))?.rawValue
                            == "while testing"
                    )
                }

                @Test func `an issue recorded from Apple's coordinates keeps its text, severity and place`() {
                    withKnownIssue {
                        NeutralTest.Apple.record("given", severity: .error, source: Source.Location(fileID: "Probe/Given.swift", filePath: "/tmp/Given.swift", line: 7, column: 3))
                    } matching: { issue in
                        issue.comments.map(\.rawValue) == ["given"]
                            && issue.sourceLocation?.fileID == "Probe/Given.swift"
                            && issue.sourceLocation?.filePath == "/tmp/Given.swift"
                            && issue.sourceLocation?.line == 7
                            && issue.sourceLocation?.column == 3
                    }
                }

                @Test func `an issue at coordinates that Swift Testing cannot hold names them in its text`() {
                    withKnownIssue {
                        NeutralTest.Apple.record(nil, severity: .error, source: Source.Location(fileID: "Nowhere.swift", filePath: nil, line: 4, column: 2))
                    } matching: { issue in
                        issue.comments.map(\.rawValue) == ["at Nowhere.swift:4:2"]
                    }
                }

                @Test func `a severity maps to the same Apple severity`() {
                    #expect(NeutralTest.Apple.severity(.warning) == .warning)
                    #expect(NeutralTest.Apple.severity(.error) == .error)
                }

                @Test func `a warning is recorded as a warning and does not fail the test`() {
                    NeutralTest.Apple.Recorder().record(
                        NeutralTest.Issue(kind: .system("warning probe"), severity: .warning)
                    )
                }

                @Test func `a known neutral issue is recorded as a known Apple issue`() {
                    NeutralTest.Apple.Recorder().record(
                        NeutralTest.Issue(kind: .system("expected known adapter probe"), isKnown: true)
                    )
                }

                @Test(.hang) func `a known neutral issue reaches the test as known`() async throws {
                    // SAFETY: an issue is recorded from whichever task runs it, so no actor can hold the list; a Mutex owns it.
                    let known = Mutex<[Bool]>([])
                    let capture = Testing.IssueHandlingTrait.compactMapIssues { issue in
                        known.withLock { $0.append(issue.isFailure) }
                        return issue
                    }
                    try await capture.provideScope(for: try #require(Testing.Test.current), testCase: nil) {
                        NeutralTest.Apple.Recorder().record(NeutralTest.Issue(kind: .system("known probe"), isKnown: true))
                    }
                    #expect(known.withLock { $0 } == [false])
                }

                #if os(Linux)
                    @Test(.hang) func `a recorded attachment is written by the test run with its name and bytes`() throws {
                        let folder = FileManager.default.temporaryDirectory.appending(path: "attachments-\(UUID())")
                        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
                        defer { try? FileManager.default.removeItem(at: folder) }
                        let run = Process()
                        run.executableURL = URL(filePath: CommandLine.arguments[0])
                        run.arguments = [
                            "--testing-library", "swift-testing", "--filter", "a neutral attachment keeps its name and exact bytes",
                            "--attachments-path", folder.path,
                        ]
                        run.standardOutput = FileHandle.nullDevice
                        run.standardError = FileHandle.nullDevice
                        try run.run()
                        run.waitUntilExit()
                        #expect(run.terminationStatus == 0)
                        let written = try Data(contentsOf: folder.appending(path: "probe.txt"))
                        #expect(Array(written) == Array("h\u{E9}llo \u{FF}\u{0}".utf8))
                    }
                #endif

                @Test func `a neutral attachment keeps its name and exact bytes`() {
                    let recorder = NeutralTest.Apple.Recorder()
                    let neutral = NeutralTest.Attachment(name: "probe.txt", string: "h\u{E9}llo \u{FF}\u{0}")
                    let apple = recorder.attachment(for: neutral)
                    #expect(apple.preferredName == "probe.txt")
                    #expect(apple.attachableValue == Array("h\u{E9}llo \u{FF}\u{0}".utf8))
                    #expect(apple.attachableValue.count == neutral.bytes.count)
                    recorder.record(neutral)
                }
            }
        }
    }
#endif
