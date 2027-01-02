#if Mutation
    import Cardinal
    import Tagged
    import Text
    import Test
    import Test_Mutation
    import Test_Coverage
    import Path
    import Testing

    @Suite struct `Test.Mutation.Platform Tests` {
        static func compiles(_ condition: Swift.String, on platform: Test::Test.Mutation.Platform = .init(system: "Linux", architecture: "x86_64")) -> Swift.Bool {
            platform.compiles("#if \(condition)\n    let a = 1\n#endif\n")
        }

        @Test func `a flag that is given decides a condition, and one that is not leaves it open`() {
            let given = Test::Test.Mutation.Platform(system: "Linux", flags: ["Glob": false, "Fast": true])
            #expect(!Self.compiles("Glob", on: given))
            #expect(!Self.compiles("Glob && Other", on: given))
            #expect(!Self.compiles("!Fast", on: given))
            #expect(Self.compiles("Fast", on: given))
            #expect(Self.compiles("Glob || Other", on: given))
            #expect(Self.compiles("!Other", on: given))
        }

        @Test func `a name that the manifest does not mention is set by no build of the tests`() {
            let known = Test::Test.Mutation.Platform(
                manifest: #"traits: [.trait(name: "Finite")], swiftSettings: [.define("FAST", .when(traits: ["Finite"])), .unsafeFlags(["-DSLOW"])]"#,
                system: "Linux"
            )
            #expect(!Self.compiles("SHADER", on: known))
            #expect(Self.compiles("!SHADER", on: known))
            for condition in ["Finite", "!Finite", "FAST", "!FAST", "SLOW", "!SLOW", "SWIFT_PACKAGE", "DEBUG", "!DEBUG", "compiler(>=6.4)"] {
                #expect(Self.compiles(condition, on: known), "\(condition)")
            }
            #expect(!Self.compiles("!SWIFT_PACKAGE", on: known))
        }

        @Test func `code under a flag nobody sets is not broken, code under a trait is, and code under DEBUG stays unbroken`() {
            let manifest = #"traits: [.trait(name: "Finite")]"#
            let text = """
                func a() {
                    #if SHADER
                        b()
                    #endif
                    #if Finite
                        c()
                    #endif
                    #if DEBUG
                        d()
                    #endif
                }
                """
            let mutations = Test::Test.Mutation.Source(text, file: "Side.swift", platform: .init(manifest: manifest, system: "Linux")).mutations
            #expect(mutations.filter { $0.kind != .body }.map(\.change) == ["`c()` deleted"])
        }

        @Test(arguments: [
            ("func a() { b() }", true), ("let a = { 1 }", true), ("var a: Int { 1 }", true), ("var a: Int { get { 1 } }", true),
            ("#if os(Linux)\nfunc a() {}\n#endif", true), ("#if os(macOS)\nlet a = 1\n#else\nfunc a() {}\n#endif", true),
            ("#if os(macOS)\nfunc a() {}\n#endif", false), ("enum A { case b }", false), ("let a = 1", false), ("protocol A { var b: Int { get } }", false),
            ("@Flag({ 1 }) struct A {}", false), ("struct A { #make { 1 } }", false), ("", false),
            ("func a() { b <+> c }", true),
        ])
        func `a file runs code where a body that this platform compiles stands in it`(text: Swift.String, runs: Swift.Bool) {
            #expect(Test::Test.Mutation.Platform(system: "Linux", architecture: "x86_64").runs(text) == runs, "\(text)")
        }

        @Test func `a library that only some targets of its system have leaves the condition open`() {
            let mac = Test::Test.Mutation.Platform(system: "macOS", architecture: "arm64")
            #expect(["canImport(UIKit)", "!canImport(UIKit)", "canImport(Darwin)"].allSatisfy { Self.compiles($0, on: mac) })
            #expect(!Self.compiles("!canImport(Darwin)", on: mac))
        }

        @Test func `a machine of another width or byte order leaves the condition open`() {
            let other = Test::Test.Mutation.Platform(system: "WASI", architecture: "wasm32")
            for condition in ["_endian(big)", "_endian(little)", "_pointerBitWidth(_32)", "_pointerBitWidth(_64)", "arch(wasm32)", "os(WASI)"] {
                #expect(Self.compiles(condition, on: other), "\(condition)")
            }
            #expect(!Self.compiles("arch(x86_64)", on: other))
            #expect(Self.compiles("_endian(little) && _pointerBitWidth(_64)"))
        }

        @Test func `a condition of another form, with no value or of an unknown name is open`() {
            for condition in ["compiler(>=6)", "hasFeature(Lifetimes)", "canImport(Kit)", "targetEnvironment(other)", "os()", "A == B", "true", "(true)", "canImport(Glibc)"] {
                #expect(Self.compiles(condition), "\(condition)")
            }
            #expect(!Self.compiles("false"))
            #expect(!Self.compiles("targetEnvironment(macCatalyst)"))
        }

        static func broken(_ text: Swift.String) -> Swift.Set<Text::Text.Line.Number> {
            .init(Test::Test.Mutation.Source(text, file: "Sources/Kit/Kit.swift", platform: .init(manifest: "", system: "Linux")).mutations.filter { $0.kind != .body }.map(\.position.line))
        }

        @Test(arguments: [
            ("#if canImport(Musl)", "#else"), ("#if canImport(Darwin) || canImport(Musl)", "#elseif canImport(Glibc)"), ("#if hasFeature(Embedded)", "#else"),
            ("#if canImport(Musl) && canImport(Glibc)", "#elseif !hasFeature(Embedded)"),
        ])
        func `the first branch that this build never compiles is not broken, and the one beside it is`(_ first: Swift.String, _ second: Swift.String) {
            #expect(Self.broken("func a(_ b: Int) -> Bool {\n\(first)\nreturn b > 1\n\(second)\nreturn b > 2\n#endif\n}") == [5])
        }

        @Test(arguments: [
            ("#if canImport(Glibc)", "#elseif canImport(Musl)"), ("#if canImport(Glibc)", "#else"), ("#if canImport(Glibc) || canImport(Musl)", "#else"),
            ("#if !hasFeature(Embedded)", "#else"), ("#if os(Linux)", "#elseif hasFeature(Embedded)"), ("#if !canImport(Musl)", "#else"),
        ])
        func `a branch after the one that this build compiles is not broken`(_ first: Swift.String, _ second: Swift.String) {
            #expect(Self.broken("func a(_ b: Int) -> Bool {\n\(first)\nreturn b > 1\n\(second)\nreturn b > 2\n#endif\n}") == [3])
        }

        @Test func `a file without a statement compiles to nothing, and one with an empty branch too`() {
            let linux = Test::Test.Mutation.Platform(system: "Linux")
            #expect(!linux.compiles("// a note"))
            #expect(!linux.compiles("#if os(Linux)\n#endif"))
            #expect(!linux.compiles("#if os(Linux)\n#if os(Windows)\nlet a = 1\n#endif\n#endif"))
        }

        @Test func `an operator this reader does not know changes no count`() {
            let text = "#if os(Linux)\nlet a = b <=> c\n@Test func d() {}\n#endif"
            #expect(Test::Test.Mutation.Platform(system: "Linux").compiles(text))
            #expect(Test::Test.Mutation.Platform(system: "Linux").tests(in: text).compiled == 1)
        }

        @Test func `the tests of a file are counted, and those this platform compiles apart`() {
            let text = """
                import Testing
                @Test func a() {}
                @Suite struct Side {
                    @Testing.Test func b() {}
                    @Testing::Test(arguments: [1]) func c(_ d: Int) {}
                    @inlinable func e() {}
                    func f() {}
                    #if os(Windows)
                        @Test func g() {}
                    #elseif Other
                        @Test func h() {}
                    #else
                        @Test func i() {}
                    #endif
                }
                final class Old: XCTestCase { func testA() {} }
                final class Older: XCTest.XCTestCase {}
                class Plain: Base {}
                class Bare {}
                class Third {}
                """
            let tests = Test::Test.Mutation.Platform(system: "Linux").tests(in: text)
            #expect(tests.declared == 8)
            #expect(tests.compiled == 7)
            #expect(Test::Test.Mutation.Platform(system: "Windows").tests(in: text).compiled == 6)
        }
    }
#endif
