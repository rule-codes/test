#if Coverage || Mutation
    import Test
    import Test_Coverage
    import Testing

    @Suite struct `Test.Coverage.Demangling Tests` {
        indirect enum Node {
            case node(Swift.String, [Node])

            func lines(_ indent: Swift.String = "") -> [Swift.String] {
                guard case .node(let text, let children) = self else { return [] }
                return ["\(indent)kind=\(text)"] + children.flatMap { $0.lines(indent + "  ") }
            }
        }

        static func type(_ name: Swift.String, _ module: Swift.String = "Swift") -> Node {
            .node("Type", [.node("Enum", [.node("Module, text=\"\(module)\"", []), .node("Identifier, text=\"\(name)\"", [])])])
        }

        static func function(takes: [Node], gives: Node) -> Node {
            .node("Type", [.node("FunctionType", [.node("ArgumentTuple", takes), .node("ReturnType", [gives])])])
        }

        static func exception(_ kind: Swift.String, _ type: Node...) -> Test::Test.Coverage.Exception? {
            let tree = Node.node("Global", [.node(kind, [.node("Module, text=\"Kit\"", [])] + type)])
            return Test::Test.Coverage.Demangling.exceptions("Demangling for $sOne\n" + tree.lines().joined(separator: "\n") + "\n$sOne ---> x")["$sOne"]
        }

        @Test func `a Never among several parameters, behind an ownership or in a generic function is one`() {
            let never = Self.type("Never")
            let int = Self.type("Int")
            func tuple(_ types: Node...) -> Node { .node("Type", [.node("Tuple", types.map { .node("TupleElement", [$0]) })]) }
            #expect(Self.exception("Function", Self.function(takes: [tuple(int, never)], gives: int)) == .takesNever)
            #expect(Self.exception("Function", Self.function(takes: [tuple(int, int)], gives: int)) == nil)
            for ownership in ["Owned", "Shared", "InOut", "Sending", "Isolated"] {
                #expect(Self.exception("Function", Self.function(takes: [.node("Type", [.node(ownership, [never])])], gives: int)) == .takesNever, "\(ownership)")
                #expect(Self.exception("Function", Self.function(takes: [.node("Type", [.node(ownership, [int])])], gives: int)) == nil, "\(ownership)")
            }
            guard case .node(_, let inner) = never else { return }
            #expect(Self.exception("Function", Self.function(takes: [.node("Type", [.node("Owned", inner)])], gives: int)) == .takesNever)
            #expect(Self.exception("Function", Self.function(takes: [.node("Type", [.node("Metatype", [never])])], gives: int)) == nil)
            let generic = Node.node("Type", [.node("DependentGenericType", [.node("DependentGenericSignature", []), Self.function(takes: [int], gives: never)])])
            #expect(Self.exception("Function", generic) == .returnsNever)
        }

        @Test func `a declaration of another kind or with another type is no exception`() {
            #expect(Self.exception("Variable", Self.type("Never")) == .returnsNever)
            #expect(Self.exception("Variable", Self.type("Int")) == nil)
            #expect(Self.exception("Variable", Self.type("Never", "Kit")) == nil)
            #expect(Self.exception("Structure", Self.type("Never")) == nil)
            #expect(Self.exception("Constructor", Self.type("Never")) == nil)
            #expect(Self.exception("ImplicitClosure", Self.function(takes: [Self.type("UnboundedRange_")], gives: Self.type("Int"))) == .unboundedSlice)
            #expect(Self.exception("ExplicitClosure", Self.function(takes: [Self.type("UnboundedRange_")], gives: Self.type("Int"))) == nil)
            #expect(Self.exception("Function", .node("Type", [.node("FunctionType", [.node("ReturnType", [Self.type("Int")])])])) == nil)
        }

        @Test func `text around the trees, and a symbol without a tree, is passed over`() {
            #expect(Test::Test.Coverage.Demangling.exceptions("kind=Global\n  kind=Variable").isEmpty)
            let tree = Node.node("Global", [.node("Variable", [Self.type("Never")])]).lines().joined(separator: "\n")
            #expect(Test::Test.Coverage.Demangling.exceptions("Demangling for $sOne\n\(tree)") == ["$sOne": .returnsNever])
            #expect(Test::Test.Coverage.Demangling.exceptions("Demangling for $sOne").isEmpty)
            let output = "note\nDemangling for $sNone\nDemangling for $sOne\n\(tree)\n$sOne ---> x\nDemangling for $sTwo\nnote\n\(tree)"
            #expect(Test::Test.Coverage.Demangling.exceptions(output) == ["$sOne": .returnsNever])
        }
    }
#endif
