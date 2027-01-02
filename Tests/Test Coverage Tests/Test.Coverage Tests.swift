#if Coverage || Mutation
    import Cardinal
    import Tagged
    import Text
    import Path
    import JSON
    import Test
    import Test_Coverage
    import Testing

    @Suite
    struct `Test.Coverage Tests` {
        static let export = """
            {"data":[{"files":[
              {"filename":"/p/Sources/Kit/Kit.swift","summary":{"lines":{"count":10,"covered":7}}},
              {"filename":"/p/Tests/Kit Tests/T.swift","summary":{"lines":{"count":4,"covered":4}}}
            ],"functions":[
              {"name":"$s3Kit4usedSiyF","count":3,"filenames":["/p/Sources/Kit/Kit.swift"],"regions":[[9,27,9,32,3,0,0,0]]},
              {"name":"Kit.swift:$s3Kit6unusedSiyF","count":0,"filenames":["/p/Sources/Kit/Kit.swift"],"regions":[[10,29,10,34,0,0,0,0]]},
              {"name":"$s3Kit4usedSiyF","count":1,"filenames":["/p/Sources/Kit/Kit.swift"],"regions":[[9,27,9,32,1,0,0,0]]},
              {"name":"$s8KitTests1tyyF","count":1,"filenames":["/p/Tests/Kit Tests/T.swift"],"regions":[[3,16,3,71,1,0,0,0]]}
            ]}],"type":"llvm.coverage.json.export","version":"2.0.1"}
            """

        static let libraries: [Test::Test.Coverage.Export.Library] = [(target: "Kit", directory: "/p/Sources/Kit")]

        @Test
        func `only functions of the library targets are read, once each with the highest count`() throws {
            let export = Test::Test.Coverage.Export(try JSON.parse(Self.export))
            let functions = export.functions(root: "/p", libraries: Self.libraries)
            #expect(functions.map(\.mangled) == ["$s3Kit4usedSiyF", "$s3Kit6unusedSiyF"])
            #expect(functions.map(\.count) == [3, 0])
            #expect(functions.map(\.line) == [9, 10])
            #expect(functions.allSatisfy { $0.file == "Sources/Kit/Kit.swift" && $0.target == "Kit" })
            let lines = export.lines(root: "/p", libraries: Self.libraries)
            #expect(lines["Kit"]?.count == 10)
            #expect(lines["Kit"]?.covered == 7)
        }

        static let deinitExport = """
            {"data":[{"files":[],"functions":[
              {"name":"$s3Kit1ACfd","count":1,"filenames":["/p/Sources/Kit/Kit.swift"],"regions":[[4,20,7,6,1,0,0,0]]},
              {"name":"$s3Kit1ACfD","count":0,"filenames":["/p/Sources/Kit/Kit.swift"],"regions":[[4,20,7,6,0,0,0,0]]},
              {"name":"$s3Kit1BCfD","count":0,"filenames":["/p/Sources/Kit/Kit.swift"],"regions":[[9,5,9,9,0,0,0,0]]}
            ]}],"type":"llvm.coverage.json.export","version":"2.0.1"}
            """

        @Test
        func `a deinit with a record of its own for deallocating is one function`() throws {
            let export = Test::Test.Coverage.Export(try JSON.parse(Self.deinitExport))
            let functions = export.functions(root: "/p", libraries: Self.libraries)
            #expect(functions.map(\.mangled) == ["$s3Kit1ACfd", "$s3Kit1BCfD"])
            #expect(functions.map(\.count) == [1, 0])
        }

        static let traitExport = """
            {"data":[{"files":[],"functions":[
              {"name":"$s5Other4usedSiyF","count":2,"filenames":["/p/Sources/Other/Other.swift"],"regions":[[3,1,3,9,2,0,0,0]]}
            ]}],"type":"llvm.coverage.json.export","version":"2.0.1"}
            """

        @Test
        func `a function is of the library whose directory holds its file`() throws {
            let libraries: [Test::Test.Coverage.Export.Library] = [
                (target: "Kit", directory: "/p/Sources/Kit"), (target: "Other", directory: "/p/Sources/Other"),
            ]
            let functions = Test::Test.Coverage.Export(try JSON.parse(Self.traitExport)).functions(root: "/p", libraries: libraries)
            #expect(functions.map(\.target) == ["Other"])
        }

        @Test
        func `every exception has words of its own`() {
            #expect(
                ([.endless, .operand, .returnsNever, .takesNever, .trapMessage, .unboundedSlice] as [Test::Test.Coverage.Exception]).map(\.spelled) == [
                    "after a loop that never ends", "closure the compiler makes for the right-hand side of ||, && or ??",
                    "returns Never, or is written inside what does", "has a Never parameter, or is written inside what does", "message of a trap",
                    "closure the compiler makes for ... in an unbounded slice, which takes a type with no values",
                ]
            )
        }

        static func export(used: Swift.Int, read: Swift.Int) -> Swift.String {
            """
            {"data":[{"files":[{"filename":"/p/Sources/Kit/Kit.swift","summary":{"lines":{"count":2,"covered":1}},
              "segments":[[1,1,\(used),true,true,false],[1,9,0,false,false,false],[2,1,\(read),true,true,false],[2,9,0,false,false,false]]}],
              "functions":[
              {"name":"$s3Kit4usedSiyF","count":\(used),"filenames":["/p/Sources/Kit/Kit.swift"],"regions":[[1,1,1,9,\(used),0,0,0]]},
              {"name":"$s3Kit4readSiyF","count":\(read),"filenames":["/p/Sources/Kit/Kit.swift"],"regions":[[2,1,2,9,\(read),0,0,0]]}
            ]}],"type":"llvm.coverage.json.export","version":"2.0.1"}
            """
        }

        @Test
        func `a function and a line that either package's tests ran have run`() throws {
            let export = Test::Test.Coverage.Export([try JSON.parse(Self.export(used: 1, read: 0)), try JSON.parse(Self.export(used: 0, read: 2))])
            let functions = export.functions(root: "/p", libraries: Self.libraries)
            #expect(functions.map(\.count) == [1, 2])
            let lines = export.lines(root: "/p", libraries: Self.libraries)
            #expect(lines["Kit"]?.count == 2)
            #expect(lines["Kit"]?.covered == 2)
        }

        @Test(arguments: ["/p/../Kit.swift", "/p/Sources//Kit.swift", "/p/./Kit.swift", "/q/Kit.swift", "/p/Sources/"])
        func `a file that has no plain path below the root is left out`(file: Swift.String) throws {
            let export = Test::Test.Coverage.Export(
                try JSON.parse(#"{"data":[{"functions":[{"name":"$sOne","count":1,"filenames":["\#(file)"],"regions":[[1,1,1,9,1,0,0,0]]}]}]}"#)
            )
            #expect(export.functions(root: "/p", libraries: [(target: "Kit", directory: "/")]).isEmpty)
        }

        static let generatedExport = """
            {"data":[{"files":[
              {"filename":"/p/Sources/Kit/Kit.swift","summary":{"lines":{"count":1,"covered":1}}},
              {"filename":"/p/Sources/Kit/Generated/Zones.swift","summary":{"lines":{"count":9,"covered":0}}}
            ],"functions":[
              {"name":"$s3Kit4usedSiyF","count":1,"filenames":["/p/Sources/Kit/Kit.swift"],"regions":[[1,1,1,9,1,0,0,0]]},
              {"name":"$s3Kit5zonesSiyF","count":0,"filenames":["/p/Sources/Kit/Generated/Zones.swift"],"regions":[[1,1,9,9,0,0,0,0]]}
            ]}],"type":"llvm.coverage.json.export","version":"2.0.1"}
            """

        @Test
        func `a function under a folder named Generated is judged or not as the caller says`() throws {
            let export = Test::Test.Coverage.Export(try JSON.parse(Self.generatedExport))
            let functions = export.functions(root: "/p", libraries: Self.libraries)
            #expect(functions.map(\.count) == [0, 1])
            #expect(export.lines(root: "/p", libraries: Self.libraries)["Kit"]?.count == 10)
            #expect(export.regions(root: "/p", libraries: Self.libraries).count == 2)
            let written: (Path::Path) -> Swift.Bool = { !Path::Path.Components($0).dropLast().contains("Generated") }
            #expect(export.lines(root: "/p", libraries: Self.libraries, judging: written)["Kit"]?.count == 1)
            #expect(export.regions(root: "/p", libraries: Self.libraries, judging: written).map(\.file) == ["Sources/Kit/Kit.swift"])
        }

        @Test
        func `the names swift demangle prints are read`() {
            let names = Test::Test.Coverage.Export.demangled("$s3Kit4usedSiyF ---> used()\n$s3Kit5PlainV7doubledSivg ---> Plain.doubled.getter\n")
            #expect(names == ["$s3Kit4usedSiyF": "used()", "$s3Kit5PlainV7doubledSivg": "Plain.doubled.getter"])
        }
    }

    extension `Test.Coverage Tests` {
        static let trapping = """
            func checked(_ value: Int) -> Int {
                precondition(value >= 0, "negative \\(value)")
                assert(value > 0 && value < 9, value > 4 ? "high" : "low")
                return value
            }
            var unrendered: Never {
                fatalError("no body")
            }
            func die() -> Never { preconditionFailure("dies") }
            struct Dead { subscript(_ value: Int) -> Swift.Never { exit(1) } }
            func named() { Swift.fatalError("by name"); Kit.fatalError("by another"); fatalError(code: 3); assert(true) }
            func fallback(_ value: String?) -> String { value ?? String(repeating: "x", count: 1) }
            """

        static func location(_ line: Swift.Int, _ column: Swift.Int) -> Text::Text.Location {
            .init(line: .init(Swift.UInt(line)), column: .init(Cardinal(Swift.UInt(column))))
        }

        static func position(of text: Swift.String) throws -> Text::Text.Location {
            let lines = Self.trapping.split(separator: "\n", omittingEmptySubsequences: false)
            let line = try #require(lines.firstIndex { $0.contains(text) })
            let range = try #require(lines[line].firstRange(of: text))
            return Self.location(line + 1, lines[line][..<range.lowerBound].utf8.count + 1)
        }

        @Test(arguments: ["\"negative", "value > 4 ?", "\"no body\"", "{ preconditionFailure", "\"dies\"", "{ exit(1) }", "\"by name\""])
        func `a trap's message and a function that returns Never are not judged`(text: Swift.String) throws {
            let position = try Self.position(of: text)
            #expect(Test::Test.Coverage.Unrecordable(source: Self.trapping).exception(line: position.line, column: position.column) != nil)
        }

        @Test(arguments: ["value >= 0", "value > 0 &&", "value < 9", "String(repeating", "return value", "\"by another\"", "3); assert"])
        func `a trap's condition and every other autoclosure stay judged`(text: Swift.String) throws {
            let position = try Self.position(of: text)
            #expect(Test::Test.Coverage.Unrecordable(source: Self.trapping).exception(line: position.line, column: position.column) == nil)
        }

        @Test(arguments: ["value < 9", "String(repeating"])
        func `the closure the compiler makes for the right-hand side of an operator is no function`(text: Swift.String) throws {
            let position = try Self.position(of: text)
            let made = Test::Test.Coverage.Function(
                target: "Kit",
                mangled: "$sMade",
                name: "implicit closure #1 in fallback(_:)",
                file: "Kit.swift",
                line: position.line,
                column: position.column,
                count: 0
            )
            #expect(Test::Test.Coverage.Unrecordable(source: Self.trapping).exception(of: made) == .operand)
        }

        @Test(arguments: [
            ("closure #1 in fallback(_:)", "String(repeating"), ("closure #1 in implicit closure #1 in fallback(_:)", "String(repeating"),
            ("implicit closure #1 in checked(_:)", "value >= 0"),
        ])
        func `a closure a person wrote, and every other autoclosure, is a function`(name: Swift.String, text: Swift.String) throws {
            let position = try Self.position(of: text)
            let written = Test::Test.Coverage.Function(
                target: "Kit",
                mangled: "$sWritten",
                name: name,
                file: "Kit.swift",
                line: position.line,
                column: position.column,
                count: 0
            )
            #expect(Test::Test.Coverage.Unrecordable(source: Self.trapping).exception(of: written) == nil)
        }

        @Test
        func `a function in a trap's message or in a property of type Never has the exception of its place`() throws {
            let source = Test::Test.Coverage.Unrecordable(source: Self.trapping)
            for (text, exception) in [("\"negative", Test::Test.Coverage.Exception.trapMessage), ("fatalError(\"no body", .returnsNever), ("exit(1)", .returnsNever)] {
                let position = try Self.position(of: text)
                let function = Test::Test.Coverage.Function(target: "Kit", mangled: "$sOne", file: "Kit.swift", line: position.line, column: position.column, count: 0)
                #expect(source.exception(of: function) == exception, "\(text)")
            }
        }
    }

    extension `Test.Coverage Tests` {
        static func after(_ loop: Swift.String, _ rest: Swift.String = "") -> Test::Test.Coverage.Exception? {
            let source = "func f() throws {\n\(loop)/* end */\(rest)\n}"
            let before = source[..<(source.firstRange(of: "/* end */")?.lowerBound ?? source.endIndex)].split(separator: "\n", omittingEmptySubsequences: false)
            let place = Self.location(before.count, (before.last?.utf8.count ?? 0) + 1)
            return Test::Test.Coverage.Unrecordable(source: source).exception(line: place.line, column: place.column)
        }

        @Test(arguments: [
            "while true { guard try next() else { return } }",
            "while true { switch next() { case 1: break; default: throw E() } }",
            "while true { for a in b { if a { break } } }",
            "a: while true { b: while next() { break b } }",
            "while true { run { while x { break } }; let c = { for a in b { break } } }",
            "repeat { step() }/* end */ while true",
            "do { while true { step() } }",
            "do { while true { try step() } } catch { return }",
            "do { while true { try step() } } catch { throw E() }",
            "do { while true { try step() } } catch { while true { step() } }",
            "while true { func g() { while x { break } } }",
            "while true { repeat { break } while next() }",
            "a: do { while true { b: while true { break b } } }",
        ])
        func `what follows a loop that never ends is not judged`(loop: Swift.String) {
            #expect(Self.after(loop) == .endless)
        }

        @Test(arguments: [
            "while true { if next() { break } }",
            "while next() { step() }",
            "while true, next() { step() }",
            "a: while true { while true { break a } }",
            "while true { repeat { step() } while next(); break }",
            "while true { while next() { step() }; break }",
            "while true { for a in b { step() }; break }",
            "while true { switch next() { default: step() }; break }",
            "do { while true { try step() } } catch {}",
            "do { step() }",
            "while true { do { break } }",
            "do { while true { try step() } } catch { log() }",
            "a: do { while true { break a } }",
            "if x { while true { step() } }",
            "if x { return }",
            "repeat { step() }/* end */ while next()",
        ])
        func `what a loop that ends or a branch leads to stays judged`(loop: Swift.String) {
            #expect(Self.after(loop, "\n    rest()") == nil)
        }
    }

    extension `Test.Coverage Tests` {
        static let stretches = """
            {"data":[{"files":[],"functions":[
              {"name":"$sOne","count":4,"filenames":["/p/Sources/Kit/Kit.swift"],
               "regions":[[1,1,9,2,4,0,0,0],[2,1,6,2,0,0,0,0],[3,1,4,2,0,0,0,0],[7,1,7,9,0,0,0,3]]},
              {"name":"$sOne","count":0,"filenames":["/p/Sources/Kit/Kit.swift"],"regions":[[1,1,9,2,0,0,0,0]]},
              {"name":"$sTwo","count":0,"filenames":["/p/Tests/Kit Tests/T.swift"],"regions":[[1,1,2,2,0,0,0,0]]}
            ]}],"type":"llvm.coverage.json.export","version":"2.0.1"}
            """

        @Test
        func `the stretches of the libraries are read once each, with the highest count, and gaps are left out`() throws {
            let regions = Test::Test.Coverage.Export(try JSON.parse(Self.stretches)).regions(root: "/p", libraries: Self.libraries)
            #expect(regions.map(\.start.line) == [1, 2, 3])
            #expect(regions.map(\.count) == [4, 0, 0])
            #expect(Test::Test.Coverage.Region.outermost(regions.filter { $0.count == 0 }).map(\.start.line) == [2])
        }

        @Test
        func `the innermost stretch says whether a place ran`() throws {
            let regions = Test::Test.Coverage.Export(try JSON.parse(Self.stretches)).regions(root: "/p", libraries: Self.libraries)
            #expect(Test::Test.Coverage.Region.ran(.init(line: 1, column: 5), in: regions))
            #expect(!Test::Test.Coverage.Region.ran(.init(line: 5, column: 5), in: regions))
            #expect(Test::Test.Coverage.Region.ran(.init(line: 8, column: 1), in: regions))
            #expect(!Test::Test.Coverage.Region.ran(.init(line: 12, column: 1), in: regions))
        }

        @Test
        func `the text of a stretch is on one line`() {
            let source = "func run() {\n    guard ready else {\n        return nil\n    }\n}\n"
            let region = Test::Test.Coverage.Region(file: "Kit.swift", start: .init(line: 2, column: 22), end: .init(line: 4, column: 6), count: 0)
            #expect(region.text(in: source) == "{ return nil }")
            #expect(region.text(in: "short").isEmpty)
        }

        @Test
        func `the text of a stretch on one line stops at its end, and a place no file has holds none`() {
            func text(_ start: Text::Text.Location, _ end: Text::Text.Location) -> Swift.String {
                Test::Test.Coverage.Region(file: "Kit.swift", start: start, end: end, count: 0).text(in: "let a = 1\nlet b = 2")
            }
            #expect(text(.init(line: 1, column: 5), .init(line: 1, column: 10)) == "a = 1")
            #expect(text(.init(line: 1, column: 9), .init(line: 2, column: 4)) == "1 let")
            #expect(text(.init(line: 1, column: 1), .init(line: 2, column: 90)) == "let a = 1 let b = 2")
            let refused: [(Text::Text.Location, Text::Text.Location)] = [
                (.init(line: 0, column: 1), .init(line: 1, column: 2)), (.init(line: 1, column: 0), .init(line: 1, column: 2)),
                (.init(line: 1, column: 1), .init(line: 1, column: 0)), (.init(line: 2, column: 1), .init(line: 1, column: 1)),
                (.init(line: 1, column: 1), .init(line: 3, column: 1)),
            ]
            for (start, end) in refused {
                #expect(text(start, end).isEmpty)
            }
        }

        static func counted(_ count: Swift.Int, _ covered: Swift.Int, executed: Swift.Int = 1, file: Swift.String = "Kit") -> Swift.String {
            """
            {"data":[{"files":[{"filename":"/p/Sources/Kit/\(file).swift","summary":{"lines":{"count":\(count),"covered":\(covered)}},
              "segments":[[\(executed),1,1,true,true,false],[\(executed),9,0,false,false,false]]}],"functions":[]}]}
            """
        }

        @Test
        func `the lines of the largest files are added up, and a number no file has counts as none`() throws {
            let most = Swift.Int(Swift.UInt32.max)
            func lines(_ exports: Swift.String...) throws -> (count: Swift.Int, covered: Swift.Int)? {
                try Test::Test.Coverage.Export(exports.map { try JSON.parse($0) }).lines(root: "/p", libraries: Self.libraries)["Kit"]
            }
            let both = try lines(Self.counted(most, most - 1), Self.counted(most, most, file: "Other"))
            #expect(both?.count == 2 * most)
            #expect(both?.covered == 2 * most - 1)
            let past = try lines(Self.counted(.max, -1), Self.counted(4, 2, file: "Other"))
            #expect(past?.count == 4)
            #expect(past?.covered == 2)
            let twice = try lines(Self.counted(2, 2), Self.counted(2, 1, executed: 2))
            #expect(twice?.covered == 2)
        }
    }

    extension `Test.Coverage Tests` {
        static let signatures = """
            Demangling for $sSlice
            kind=Global
              kind=ImplicitClosure
                kind=Function
                  kind=Module, text="Kit"
                  kind=Identifier, text="f"
                  kind=Type
                    kind=FunctionType
                      kind=ArgumentTuple
                        kind=Type
                          kind=Structure
                            kind=Module, text="Swift"
                            kind=Identifier, text="String"
                      kind=ReturnType
                        kind=Type
                          kind=Structure
                            kind=Module, text="Swift"
                            kind=Identifier, text="Substring"
                kind=Number, index=0
                kind=Type
                  kind=FunctionType
                    kind=ArgumentTuple
                      kind=Type
                        kind=Enum
                          kind=Module, text="Swift"
                          kind=Identifier, text="UnboundedRange_"
                    kind=ReturnType
                      kind=Type
                        kind=Tuple
            $sSlice ---> x
            Demangling for $sOtherClosure
            kind=Global
              kind=ImplicitClosure
                kind=Function
                  kind=Module, text="Kit"
                  kind=Identifier, text="f"
                  kind=Type
                    kind=FunctionType
                      kind=ArgumentTuple
                        kind=Type
                          kind=Structure
                            kind=Module, text="Swift"
                            kind=Identifier, text="String"
                      kind=ReturnType
                        kind=Type
                          kind=Structure
                            kind=Module, text="Swift"
                            kind=Identifier, text="Substring"
                kind=Number, index=0
                kind=Type
                  kind=FunctionType
                    kind=ArgumentTuple
                      kind=Type
                        kind=Structure
                          kind=Module, text="Swift"
                          kind=Identifier, text="Int"
                    kind=ReturnType
                      kind=Type
                        kind=Tuple
            $sOtherClosure ---> x
            Demangling for $sDies
            kind=Global
              kind=Function
                kind=Module, text="Kit"
                kind=Identifier, text="f"
                kind=Type
                  kind=FunctionType
                    kind=ArgumentTuple
                      kind=Type
                        kind=Tuple
                    kind=ReturnType
                      kind=Type
                        kind=Enum
                          kind=Module, text="Swift"
                          kind=Identifier, text="Never"
            $sDies ---> x
            Demangling for $sTaken
            kind=Global
              kind=Function
                kind=Module, text="Kit"
                kind=Identifier, text="f"
                kind=Type
                  kind=FunctionType
                    kind=ArgumentTuple
                      kind=Type
                        kind=Enum
                          kind=Module, text="Swift"
                          kind=Identifier, text="Never"
                    kind=ReturnType
                      kind=Type
                        kind=Enum
                          kind=Module, text="Swift"
                          kind=Identifier, text="Int"
            $sTaken ---> x
            Demangling for $sClosure
            kind=Global
              kind=ExplicitClosure
                kind=Function
                  kind=Module, text="Kit"
                  kind=Identifier, text="f"
                  kind=Type
                    kind=FunctionType
                      kind=ArgumentTuple
                        kind=Type
                          kind=Enum
                            kind=Module, text="Swift"
                            kind=Identifier, text="Int"
                      kind=ReturnType
                        kind=Type
                          kind=Enum
                            kind=Module, text="Swift"
                            kind=Identifier, text="Int"
                kind=Number, index=0
                kind=Type
                  kind=FunctionType
                    kind=ArgumentTuple
                      kind=Type
                        kind=Enum
                          kind=Module, text="Swift"
                          kind=Identifier, text="Never"
                    kind=ReturnType
                      kind=Type
                        kind=Enum
                          kind=Module, text="Swift"
                          kind=Identifier, text="Int"
            $sClosure ---> x
            Demangling for $sInDies
            kind=Global
              kind=ExplicitClosure
                kind=Function
                  kind=Module, text="Kit"
                  kind=Identifier, text="f"
                  kind=Type
                    kind=FunctionType
                      kind=ArgumentTuple
                        kind=Type
                          kind=Tuple
                      kind=ReturnType
                        kind=Type
                          kind=Enum
                            kind=Module, text="Swift"
                            kind=Identifier, text="Never"
                kind=Number, index=0
                kind=Type
                  kind=FunctionType
                    kind=ArgumentTuple
                      kind=Type
                        kind=Tuple
                    kind=ReturnType
                      kind=Type
                        kind=Enum
                          kind=Module, text="Swift"
                          kind=Identifier, text="Int"
            $sInDies ---> x
            Demangling for $sInTaken
            kind=Global
              kind=ExplicitClosure
                kind=Function
                  kind=Module, text="Kit"
                  kind=Identifier, text="f"
                  kind=Type
                    kind=FunctionType
                      kind=ArgumentTuple
                        kind=Type
                          kind=Enum
                            kind=Module, text="Swift"
                            kind=Identifier, text="Never"
                      kind=ReturnType
                        kind=Type
                          kind=Enum
                            kind=Module, text="Swift"
                            kind=Identifier, text="Int"
                kind=Number, index=0
                kind=Type
                  kind=FunctionType
                    kind=ArgumentTuple
                      kind=Type
                        kind=Tuple
                    kind=ReturnType
                      kind=Type
                        kind=Enum
                          kind=Module, text="Swift"
                          kind=Identifier, text="Int"
            $sInTaken ---> x
            Demangling for $sProperty
            kind=Global
              kind=Getter
                kind=Variable
                  kind=Type
                    kind=Enum
                      kind=Module, text="Swift"
                      kind=Identifier, text="Never"
            $sProperty ---> x
            Demangling for $sOrdinary
            kind=Global
              kind=Function
                kind=Module, text="Kit"
                kind=Identifier, text="f"
                kind=Type
                  kind=FunctionType
                    kind=ArgumentTuple
                      kind=Type
                        kind=Enum
                          kind=Module, text="Swift"
                          kind=Identifier, text="Int"
                    kind=ReturnType
                      kind=Type
                        kind=Enum
                          kind=Module, text="Swift"
                          kind=Identifier, text="Int"
            $sOrdinary ---> x
            Demangling for $sReturnsClosure
            kind=Global
              kind=Function
                kind=Module, text="Kit"
                kind=Identifier, text="f"
                kind=Type
                  kind=FunctionType
                    kind=ArgumentTuple
                      kind=Type
                        kind=Tuple
                    kind=ReturnType
                      kind=Type
                        kind=FunctionType
                          kind=ArgumentTuple
                            kind=Type
                              kind=Enum
                                kind=Module, text="Swift"
                                kind=Identifier, text="Never"
                          kind=ReturnType
                            kind=Type
                              kind=Enum
                                kind=Module, text="Swift"
                                kind=Identifier, text="Int"
            $sReturnsClosure ---> x
            """

        @Test(arguments: ["$sDies", "$sProperty", "$sInDies"])
        func `what returns Never, and what is written inside it, is an exception`(symbol: Swift.String) {
            #expect(Test::Test.Coverage.Demangling.exceptions(Self.signatures)[symbol] == .returnsNever)
        }

        @Test(arguments: ["$sTaken", "$sClosure", "$sInTaken"])
        func `what has a Never parameter, and what is written inside it, is an exception`(symbol: Swift.String) {
            #expect(Test::Test.Coverage.Demangling.exceptions(Self.signatures)[symbol] == .takesNever)
        }

        @Test
        func `the closure of an unbounded slice is an exception, another implicit closure is judged`() {
            let found = Test::Test.Coverage.Demangling.exceptions(Self.signatures)
            #expect(found["$sSlice"] == .unboundedSlice)
            #expect(found["$sOtherClosure"] == nil)
        }

        @Test(arguments: ["$sOrdinary", "$sReturnsClosure"])
        func `an ordinary function beside them is still judged`(symbol: Swift.String) {
            #expect(Test::Test.Coverage.Demangling.exceptions(Self.signatures)[symbol] == nil)
        }

        @Test
        func `a trap's message is an exception of its own`() throws {
            let position = try Self.position(of: "\"negative")
            let source = Test::Test.Coverage.Unrecordable(source: Self.trapping)
            #expect(source.exception(line: position.line, column: position.column) == .trapMessage)
        }
    }
#endif
