#if Coverage || Mutation
    import Cardinal
    import Tagged
    import Text
    import Path
    import JSON
    import Test
    import Test_Coverage
    import Testing

    @Suite struct `Test.Coverage.Export Tests` {
        static let libraries: [Test::Test.Coverage.Export.Library] = [(target: "Kit", directory: "/p/Sources/Kit")]

        static func segments(_ segments: Swift.String) throws -> Swift.Int? {
            let file = #"{"filename":"/p/Sources/Kit/Kit.swift","summary":{"lines":{"count":100,"covered":0}},"segments":"#
            func read(_ segments: Swift.String) throws -> JSON { try JSON.parse(#"{"data":[{"files":["# + file + segments + "}]}]}") }
            return Test::Test.Coverage.Export([try read("[]"), try read(segments)]).lines(root: "/p", libraries: Self.libraries)["Kit"]?.covered
        }

        @Test func `a record without its lists or numbers holds nothing, or zero`() throws {
            for text in [#"{}"#, #"{"data":[{}]}"#, #"{"data":[{"functions":[{}],"files":[{}]}]}"#] {
                let export = Test::Test.Coverage.Export(try JSON.parse(text))
                #expect(export.functions(root: "/p", libraries: Self.libraries).isEmpty)
                #expect(export.regions(root: "/p", libraries: Self.libraries).isEmpty)
                #expect(export.lines(root: "/p", libraries: Self.libraries).isEmpty)
            }
            let bare = #"{"filenames":["/p/Sources/Kit/Kit.swift"],"name":"one","regions":[3,["a",1,2,3,0,0,0,0],[1,1,1,9,0,0,0],[1,1,1,9,0,1,0,0],[1,1,1,9,0,-1,0,0]]}"#
            let export = Test::Test.Coverage.Export(
                try JSON.parse(#"{"data":[{"functions":["# + bare + #",{"filenames":["/p/Sources/Kit/Kit.swift"],"name":"two"}],"files":[{"filename":"/p/Sources/Kit/Kit.swift"}]}]}"#)
            )
            #expect(
                export.functions(root: "/p", libraries: Self.libraries)
                    == ["one", "two"].map { .init(target: "Kit", mangled: $0, file: "Sources/Kit/Kit.swift", line: 0, column: 0, count: 0) }
            )
            #expect(export.regions(root: "/p", libraries: Self.libraries).map(\.start) == [.init(line: 0, column: 1)])
            #expect(export.lines(root: "/p", libraries: Self.libraries)["Kit"]?.count == 0)
        }

        @Test func `a folder is the same with and without a slash at its end, and a file outside the root keeps its whole path`() throws {
            let one = #"{"data":[{"functions":[{"name":"$sOne","count":1,"filenames":["/q/Kit/Kit.swift"],"regions":[[1,1,1,9,1,0,0,0]]}]}]}"#
            let export = Test::Test.Coverage.Export(try JSON.parse(one))
            func files(_ root: Swift.String, _ directory: Swift.String) -> [Swift.String] {
                export.functions(root: root, libraries: [(target: "Kit", directory: directory)]).map(\.file.description)
            }
            #expect(files("/q", "/q/Kit") == ["Kit/Kit.swift"])
            #expect(files("/q/", "/q/Kit/") == ["Kit/Kit.swift"])
            #expect(files("/q", "/q/Ki") == [])
            #expect(files("/p", "/q/Kit") == files("/p/", "/q/Kit/"))
        }

        @Test func `the regions of an excepted function are left out`() throws {
            func function(_ name: Swift.String, _ line: Swift.Int) -> Swift.String {
                #"{"name":"\#(name)","count":0,"filenames":["/p/Sources/Kit/Kit.swift"],"regions":[[\#(line),1,\#(line),9,0,0,0,0]]}"#
            }
            let export = Test::Test.Coverage.Export(try JSON.parse(#"{"data":[{"functions":["# + function("Kit.swift:$sOne", 1) + "," + function("$sTwo", 2) + "]}]}"))
            #expect(export.regions(root: "/p", libraries: Self.libraries, excepting: ["$sOne"]).map(\.start.line) == [2])
            #expect(export.regions(root: "/p", libraries: Self.libraries).map(\.start.line) == [1, 2])
        }

        @Test func `a static function of a C header that never ran is excepted, and a C function compiled out of line is judged`() throws {
            func function(_ name: Swift.String, _ file: Swift.String, _ line: Swift.Int, _ count: Swift.Int) -> Swift.String {
                #"{"name":"\#(name)","count":\#(count),"filenames":["/p/Sources/Kit/\#(file)"],"regions":[[\#(line),1,\#(line),9,\#(count),0,0,0]]}"#
            }
            let functions = [
                function("kit.c:inlined", "kit.h", 1, 0),
                function("kit.c:called", "kit.h", 2, 3),
                function("linked", "kit.c", 3, 0),
                function("kit.c:helper", "kit.c", 4, 0),
                function("$s3Kit3oneyyF", "Kit.swift", 5, 0),
            ]
            let files = ["kit.h", "kit.c"].map { #"{"filename":"/p/Sources/Kit/\#($0)","summary":{"lines":{"count":2,"covered":\#($0 == "kit.h" ? 1 : 0)}},"segments":[]}"# }
            let export = Test::Test.Coverage.Export(
                try JSON.parse(#"{"data":[{"functions":["# + functions.joined(separator: ",") + #"],"files":["# + files.joined(separator: ",") + "]}]}")
            )
            let read = export.functions(root: "/p", libraries: Self.libraries)
            let excepted = read.filter { Test::Test.Coverage.Exception(header: $0) == .headerStatic }.map(\.mangled)
            #expect(excepted == ["kit.c:inlined"])
            let lines = export.lines(root: "/p", libraries: Self.libraries, excepting: Swift.Set(excepted))["Kit"]
            #expect(lines?.count == 3)
            #expect(lines?.covered == 1)
        }

        @Test func `a line runs that a counted stretch starts on or goes on over, and a skipped one does not`() throws {
            #expect(try Self.segments("[]") == 0)
            #expect(try Self.segments("[[7,1,2,true,true,false],[7,9,0,false,false,false]]") == 1)
            #expect(try Self.segments("[[1,1,2,true,true,false],[4,2,0,false,false,false]]") == 4)
            #expect(try Self.segments("[[1,1,0,true,true,false],[2,1,3,true,true,false],[2,9,0,true,false,false],[4,2,0,false,false,false]]") == 1)
            #expect(try Self.segments("[[1,1,2,true,true,false],[2,1,0,false,true,false],[4,1,2,true,false,false],[5,2,0,false,false,false]]") == 2)
            #expect(try Self.segments("[[1,1,0,true,true,false],[2,1,3,true,true,true],[3,1,0,false,false,false]]") == 1)
            #expect(try Self.segments("[[2,1,3,true,false,false],[3,1,0,false,false,false]]") == 1)
            #expect(try Self.segments("[[9,1,3,true,true,false],[3,1,0,false,false,false]]") == 0)
            #expect(try Self.segments("[[1],[1,1,\"a\",1,1,1]]") == 0)
        }

        @Test func `the record that covers more lines is the one the other adds to`() throws {
            func read(_ covered: Swift.Int, _ lines: Swift.ClosedRange<Swift.Int>) throws -> JSON {
                let segments = "[[\(lines.lowerBound),1,1,true,true,false],[\(lines.upperBound),9,0,false,false,false]]"
                return try JSON.parse(
                    #"{"data":[{"files":[{"filename":"/p/Sources/Kit/Kit.swift","summary":{"lines":{"count":9,"covered":\#(covered)}},"segments":\#(segments)}]}]}"#
                )
            }
            let (long, short, again) = (try read(3, 2...4), try read(2, 1...2), try read(1, 1...2))
            for records in [[short, long], [long, short], [long, short, again]] {
                #expect(Test::Test.Coverage.Export(records).lines(root: "/p", libraries: Self.libraries)["Kit"]?.covered == 4)
            }
        }

        @Test func `a line of swift demangle without an arrow gives no name`() {
            #expect(Test::Test.Coverage.Export.demangled("note\n$sOne ---> one ---> two\n") == ["$sOne": "one ---> two"])
        }
    }
#endif
