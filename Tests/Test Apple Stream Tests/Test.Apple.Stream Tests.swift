#if Stream
    import JSON
    import Test
    import Test_Apple_Stream
    import Testing

    @Suite struct `Test.Apple.Stream Tests` {
        static func test(_ name: Swift.String, line: Swift.Int) throws -> JSON {
            try JSON.parse(
                #"{"kind":"test","payload":{"id":"A.\#(name)()/A Tests.swift:\#(line):6","kind":"function","name":"\#(name)()","#
                    + #""sourceLocation":{"_filePath":"/kit/Tests/A Tests/A Tests.swift","line":\#(line)}},"version":0}"#
            )
        }

        static func event(_ kind: Swift.String, _ name: Swift.String, line: Swift.Int, at instant: Swift.Double) throws -> JSON {
            try JSON.parse(
                #"{"kind":"event","payload":{"kind":"\#(kind)","testID":"A.\#(name)()/A Tests.swift:\#(line):6","#
                    + #""instant":{"absolute":\#(instant)}},"version":0}"#
            )
        }

        static func issue(_ text: Swift.String, _ name: Swift.String, line: Swift.Int) throws -> JSON {
            try JSON.parse(
                #"{"kind":"event","payload":{"kind":"issueRecorded","testID":"A.\#(name)()/A Tests.swift:\#(line):6","#
                    + #""issue":{"isKnown":false,"severity":"error"},"messages":[{"text":"\#(text)"}],"instant":{"absolute":1}},"version":0}"#
            )
        }

        @Test func `a test is late when every failure of it is its time limit`() throws {
            let limit = "Time limit was exceeded: 60.000 seconds"
            let stream = Test::Test.Apple.Stream(
                [
                    try Self.test("one", line: 3), try Self.test("two", line: 7),
                    try Self.issue(limit, "one", line: 3),
                    try Self.issue(limit, "two", line: 7), try Self.issue("Expectation failed: false", "two", line: 7),
                ],
                root: "/kit"
            )
            #expect(stream.failed.count == 2)
            #expect(stream.late.map(\.name) == ["one()"])
        }

        @Test func `a test's time is from its start to its end, and the test without an end is the one that ran`() throws {
            let stream = Test::Test.Apple.Stream(
                [
                    try Self.test("one", line: 3), try Self.test("two", line: 7),
                    try Self.event("testStarted", "one", line: 3, at: 10), try Self.event("testEnded", "one", line: 3, at: 10.25),
                    try Self.event("testStarted", "two", line: 7, at: 11),
                ],
                root: "/kit"
            )
            #expect(stream.ended.map(\.wall) == [.milliseconds(250)])
            #expect(stream.ended.map(\.test.place) == [.init(source: "Tests/A Tests/A Tests.swift", line: 3)])
            #expect(stream.running?.name == "two()")
        }

        @Test(arguments: [1e300, -1e300, 0x1p62]) func `an event at an instant no clock gives is left out`(instant: Swift.Double) throws {
            let records = [
                try Self.test("one", line: 3), try Self.event("testStarted", "one", line: 3, at: 1),
                try Self.event("testEnded", "one", line: 3, at: instant),
            ]
            let stream = Test::Test.Apple.Stream(records, root: "/kit")
            #expect(stream.ended.isEmpty)
            #expect(stream.unended.map(\.name) == ["one()"])
        }

        @Test func `a test with an issue failed, and one with a known issue did not`() throws {
            let issue = { (name: Swift.String, line: Swift.Int, isKnown: Swift.Bool) throws in
                try JSON.parse(
                    #"{"kind":"event","payload":{"kind":"issueRecorded","testID":"A.\#(name)()/A Tests.swift:\#(line):6","#
                        + #""issue":{"isKnown":\#(isKnown)},"instant":{"absolute":1}},"version":0}"#
                )
            }
            let records = [try Self.test("one", line: 3), try Self.test("two", line: 7), try issue("one", 3, false), try issue("two", 7, true)]
            #expect(Test::Test.Apple.Stream(records, root: "/kit").failed.map(\.name) == ["one()"])
        }

        @Test(arguments: [
            (#"[{"text":"Test one() skipped: \"no database\""}]"#, "no database"), (#"[{"text":"Test one() skipped: on Linux"}]"#, "on Linux"),
            (#"[{"text":"Test one() skipped: \""}]"#, "\""), (#"[{"text":"Test one() skipped: \"open"}]"#, "\"open"),
            (#"[{"text":"Test one() skipped: shut\""}]"#, "shut\""), (#"[{"text":"Test one() skipped: \"\""}]"#, ""),
            (#"[{"text":"Test one() skipped: a skipped: b"}]"#, "a skipped: b"), (#"[{"text":"Test one() was left out"}]"#, ""), ("[]", ""), ("1", ""),
        ])
        func `a skipped test has the comment of its message, without the quotes around it`(messages: Swift.String, comment: Swift.String) throws {
            let skip = { (kind: Swift.String, id: Swift.String) throws in
                try JSON.parse(#"{"kind":"event","payload":{"kind":"\#(kind)","testID":"\#(id)","messages":\#(messages)}}"#)
            }
            let place = Test::Test.Apple.Stream.Place(source: "Tests/A Tests/A Tests.swift", line: 3)
            let one = "A.one()/A Tests.swift:3:6"
            let placeless = try JSON.parse(#"{"kind":"test","payload":{"id":"two","kind":"function"}}"#)
            let stream = Test::Test.Apple.Stream([try Self.test("one", line: 3), placeless, try skip("testSkipped", one), try skip("testSkipped", "two")], root: "/kit")
            #expect(stream.skipped == [place: comment])
            #expect(stream.contained == [place])
            #expect(Test::Test.Apple.Stream([try Self.test("one", line: 3), try skip("testStarted", one)], root: "/kit").skipped.isEmpty)
        }

        @Test func `the tests that did not end stand in the order they began, by name, place or id as far as stated`() throws {
            let test = { (id: Swift.String, rest: Swift.String) throws in
                try JSON.parse(#"{"kind":"test","payload":{"id":"\#(id)","kind":"function"\#(rest)}}"#)
            }
            let start = { (id: Swift.String, instant: Swift.Double) throws in
                try JSON.parse(#"{"kind":"event","payload":{"kind":"testStarted","testID":"\#(id)","instant":{"absolute":\#(instant)}}}"#)
            }
            let stream = Test::Test.Apple.Stream(
                [
                    try JSON.parse(#"{"kind":"test","payload":{"id":"S","kind":"suite"}}"#), try test("c", ""),
                    try test("b", #","name":"b()","displayName":"B","sourceLocation":{"filePath":"/other/B.swift","line":2}"#),
                    try test("a", #","sourceLocation":{"line":2}"#), try start("S", 0), try start("c", 1), try start("b", 1), try start("a", 2),
                ],
                root: "/kit"
            )
            #expect(stream.unended.map(\.name) == ["B", "c", "a"])
            #expect(stream.unended.map(\.place) == [.init(source: "/other/B.swift", line: 2), nil, nil])
        }

        @Test func `a file that Windows names with backslashes is placed within its package`() throws {
            let record = try JSON.parse(
                #"{"kind":"test","payload":{"id":"one","kind":"function","sourceLocation":{"filePath":"C:\\kit\\Tests\\A.swift","line":3}}}"#
            )
            #expect(Test::Test.Apple.Stream([record], root: #"C:\kit"#).contained == [.init(source: "Tests/A.swift", line: 3)])
            #expect(Test::Test.Apple.Stream([record], root: "C:/kit").contained == [.init(source: "Tests/A.swift", line: 3)])
        }

        @Test func `a failed test is filtered by its whole id, read literally, and its place is written as source and line`() throws {
            let stream = Test::Test.Apple.Stream([try Self.test("one", line: 3), try Self.issue("Expectation failed: false", "one", line: 3)], root: "/kit")
            #expect(stream.failed.map(\.filter) == [#"^A\.one\(\)\/A Tests\.swift:3:6$"#])
            #expect(stream.failed.compactMap(\.place).map(\.description) == ["Tests/A Tests/A Tests.swift:3"])
        }

        @Test func `no test runs once the last one ended`() throws {
            let records = [
                try Self.test("one", line: 3), try Self.event("testStarted", "one", line: 3, at: 1), try Self.event("testEnded", "one", line: 3, at: 2),
            ]
            #expect(Test::Test.Apple.Stream(records, root: "/kit").running == nil)
        }
    }
#endif
