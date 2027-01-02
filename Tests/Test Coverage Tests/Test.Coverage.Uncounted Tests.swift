#if Coverage || Mutation
    import Cardinal
    import Tagged
    import Text
    import Test
    import Path
    import JSON
    import Testing

    @testable import Test_Coverage

    @Suite struct `Test.Coverage.Uncounted Tests` {
        static let source = """
            public func pack<each T>(_ x: repeat each T) -> Int {
                var n = 0
                for y in repeat each x {
                    if n > 1 { return n } else { n += 2 }
                    n += "\\(y)" == "a" ? 1 : 2
                    switch n {
                    case 0: n = 3
                    default: n = 4
                    }
                    n += 5
                }
                return n
            }
            """

        static func region(
            _ start: (Text::Text.Line.Number, Text::Text.Line.Column),
            _ end: (Text::Text.Line.Number, Text::Text.Line.Column),
            _ count: Swift.Int
        ) -> Test::Test.Coverage.Region {
            .init(file: "Kit.swift", start: .init(line: start.0, column: start.1), end: .init(line: end.0, column: end.1), count: count)
        }

        static func regions(entry: Swift.Int) -> [Test::Test.Coverage.Region] {
            [
                region((1, 53), (13, 2), entry), region((3, 28), (11, 6), 0), region((4, 12), (4, 17), 0),
                region((4, 18), (4, 30), 0), region((4, 36), (4, 46), 0), region((4, 46), (11, 6), 0),
                region((5, 30), (5, 31), 0), region((5, 34), (5, 35), 0), region((7, 9), (7, 22), 0),
                region((8, 9), (8, 23), entry), region((9, 10), (11, 6), 0),
            ]
        }

        @Test func `the body of a loop over a pack has the count of the code around the loop, and a branch in it its own`() {
            let read = Test::Test.Coverage.Uncounted(source: Self.source).counted(Self.regions(entry: 3))
            #expect(read.map(\.count) == [3, 3, 3, 0, 3, 3, 0, 3, 0, 3, 0])
        }

        @Test func `a loop over a pack in a function that never ran has not run`() {
            #expect(Test::Test.Coverage.Uncounted(source: Self.source).counted(Self.regions(entry: 0)).allSatisfy { $0.count == 0 })
        }

        @Test func `an ordinary loop, and a closure in the body with a record of its own, keep their counts`() {
            let regions = Self.regions(entry: 3)
            let ordinary = Test::Test.Coverage.Uncounted(source: Self.source.replacing("repeat each x", with: "[x]"))
            #expect(ordinary.counted(regions) == regions)
            let closure = [Self.region((5, 34), (5, 35), 0)]
            #expect(Test::Test.Coverage.Uncounted(source: Self.source).counted(closure) == closure)
            let alone = [Self.region((3, 28), (11, 6), 0)]
            #expect(Test::Test.Coverage.Uncounted(source: Self.source).counted(alone) == alone)
        }

        @Test func `each branch in the body has a count of its own, and the body of a do has not`() {
            let source = """
                func pack<each T>(_ x: repeat each T) {
                    for y in repeat each x {
                        for a in b { c() }
                        while d { e() }
                        guard f else { g() }
                        repeat { h() } while i
                        do { j() } catch { k() }
                        l()
                    }
                }
                """
            let pack = Test::Test.Coverage.Uncounted(source: source)
            func isCounted(_ line: Text::Text.Line.Number, _ column: Text::Text.Line.Column) -> Swift.Bool { pack.loop(of: .init(line: line, column: column)) == nil }
            #expect(isCounted(3, 22) && isCounted(4, 19) && isCounted(5, 24) && isCounted(6, 18) && isCounted(7, 28))
            #expect(!isCounted(7, 14) && !isCounted(8, 9) && !isCounted(3, 9))
            #expect(isCounted(1, 1) && isCounted(10, 1))
        }

        @Test func `a loop over a pack in another takes the count of the code around both`() {
            let source = "func both() {\n    for x in repeat each a {\n        for y in repeat each b {\n            use(x, y)\n        }\n    }\n}\n"
            let regions = [Self.region((1, 13), (7, 2), 2), Self.region((2, 28), (6, 6), 0), Self.region((3, 32), (5, 10), 0)]
            #expect(Test::Test.Coverage.Uncounted(source: source).counted(regions).map(\.count) == [2, 2, 2])
        }

        @Test func `an export reads the body as run, in its stretches and its lines`() throws {
            let file = "/p/Sources/Kit/Kit.swift"
            let source = "func pack() {\n    for x in repeat each a {\n        use(x)\n    }\n}\n"
            let text = """
                {"data":[{"files":[{"filename":"\(file)","summary":{"lines":{"count":5,"covered":3}},
                  "segments":[[1,13,1,true,true,false],[2,28,0,true,true,false],[4,6,1,true,false,false],[5,2,0,false,false,false]]}],
                  "functions":[{"name":"$sPack","count":1,"filenames":["\(file)"],"regions":[[1,13,5,2,1,0,0,0],[2,28,4,6,18446744073709551615,0,0,0]]}]}]}
                """
            let export = Test::Test.Coverage.Export(try JSON.parse(text))
            let libraries: [Test::Test.Coverage.Export.Library] = [(target: "Kit", directory: "/p/Sources/Kit")]
            let uncounted = ["Sources/Kit/Kit.swift": Test::Test.Coverage.Uncounted(source: source)]
            #expect(export.regions(root: "/p", libraries: libraries).map(\.count) == [1, 0])
            #expect(export.regions(root: "/p", libraries: libraries, uncounted: uncounted).map(\.count) == [1, 1])
            #expect(export.lines(root: "/p", libraries: libraries)["Kit"]?.covered == 3)
            #expect(export.lines(root: "/p", libraries: libraries, uncounted: uncounted)["Kit"]?.covered == 5)
            let bare = Test::Test.Coverage.Export(
                try JSON.parse(text.replacing("\"name\":\"$sPack\"", with: "\"name\":\"$sPack\",\"filenames\":[]").replacing("\"filenames\":[\"\(file)\"]", with: "\"none\":[]"))
            )
            #expect(bare.regions(root: "/p", libraries: libraries).isEmpty)
            #expect(bare.lines(root: "/p", libraries: libraries, uncounted: uncounted)["Kit"]?.covered == 3)
            #expect(export.lines(root: "/p", libraries: libraries, judging: { _ in false }).isEmpty)
        }
    }
#endif
