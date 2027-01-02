#if Mutation
    import Cardinal
    import Tagged
    import Text
    import Path
    import Test
    import Test_Mutation
    import Test_Coverage
    import Testing

    @Suite struct `Test.Mutation.Edge Tests` {
        static func shifts(_ line: Swift.String, marks: Swift.String, more: Swift.String = "", beside: [Swift.String] = []) -> Swift.Int {
            let text = "struct Ledger {\n    let end: Int\n    var marks: \(marks)\n    \(more)\n    func a(_ i: Int) { \(line) }\n}"
            return Test::Test.Mutation.Source(text, file: "Side.swift", uses: .init([text] + beside)).mutations.count { $0.kind == .comparison && $0.position.line == 5 && $0.change.hasPrefix("`i <") }
        }

        static let span = "Swift::Span<Int> { unsafe Swift::Span(_unsafeStart: base, count: end) }"

        @Test(arguments: [
            span, "Swift.Span<Int> { return unsafe Swift.Span(_unsafeStart: base, count: end) }",
            "Swift::Span<Int> { let a = unsafe Swift::Span(_unsafeStart: base, count: end); return _overrideLifetime(a, borrowing: self) }",
        ])
        func `a span whose count the code states ends there`(marks: Swift.String) {
            #expect(Self.shifts("precondition(i < end && marks[i] > 1)", marks: marks) == 0)
            #expect(Self.shifts("precondition(i < marks.count && marks[i] > 1)", marks: marks) == 0)
        }

        @Test(arguments: [
            "Swift::Span<Int>", "Swift::Span<Int> { let a = 1 }", "Swift::Span<Int> { get { b } set { c } }", "Swift::Span<Int> { base }",
            "Swift::Span<Int> { Swift::Span(_unsafeElements: base) }", "Swift::Span<Int> { base.bytes(count: end) }",
            "Swift::Span<Int> { var a = Swift::Span(_unsafeStart: base, count: end); return _overrideLifetime(a, borrowing: self) }",
            "Swift::Span<Int> { let a = Swift::Span(_unsafeStart: base, count: end); return _overrideLifetime(b, borrowing: self) }",
            "Swift::Span<Int> { let a = Swift::Span(_unsafeStart: base, count: end); return taken(a) }",
            "Swift::Span<Int> { b(); c(); return Swift::Span(_unsafeStart: base, count: end) }", "UnsafePointer<Int> { base }",
        ])
        func `a span whose count is not known leaves the bound to be shifted`(marks: Swift.String) {
            #expect(Self.shifts("precondition(i < end && marks[i] > 1)", marks: marks) == 1)
        }

        @Test func `the next condition is read through parentheses, a sign and a function with one parameter`() {
            for line in ["precondition(i < end && (marks[i]) > 1)", "precondition(i < end && -marks[i] > 1)", "precondition((i < end && b) && marks[i] > 1)"] {
                #expect(Self.shifts(line, marks: Self.span) == 0, "\(line)")
            }
            for reader in ["func isTaken(place: Int) -> Bool { marks[place] == 1 }", "func isTaken(at place: Int) -> Bool { return marks[place] == 1 }"] {
                #expect(Self.shifts("precondition(i < end && isTaken(i))", marks: Self.span, more: reader) == 0, "\(reader)")
            }
        }

        @Test func `a bound outside a precondition, or in a condition that is not surely read, is shifted`() {
            let guarded = "guard check(i < end && marks[i] > 1) else { return }"
            #expect(Self.shifts(guarded, marks: Self.span) == 1)
            #expect(Self.shifts("guard (i < end, marks[i] > 1).0 else { return }", marks: Self.span) == 1)
            #expect(Self.shifts("precondition(i <= end && marks[i] > 1)", marks: Self.span) == 1)
            #expect(Self.shifts("precondition(i < end && marks[safe: i] > 1)", marks: Self.span) == 1)
            #expect(Self.shifts("precondition(i < end && marks[i, i] > 1)", marks: Self.span) == 1)
            #expect(Self.shifts("precondition(i < end && marks[i + 1] > 1)", marks: Self.span) == 1)
        }

        @Test func `a name that another file declares too says nothing about the end`() {
            #expect(Self.shifts("precondition(i < end && marks[i] > 1)", marks: Self.span, beside: ["struct Other { var other: [Int] }"]) == 0)
            #expect(Self.shifts("precondition(i < end && marks[i] > 1)", marks: Self.span, beside: ["struct Other { var marks: [Int] }"]) == 1)
            let reader = "func isTaken(_ place: Int) -> Bool { marks[place] == 1 }"
            #expect(Self.shifts("precondition(i < end && isTaken(i))", marks: Self.span, more: reader, beside: ["struct Other { \(reader) }"]) == 1)
        }

        @Test func `a function that reserves in two files is not known to do only that`() {
            let text = "struct Writer {\n    mutating func write() { reserve(room: a == b ? 1 : 2) }\n    mutating func reserve(room: Int) { bytes.reserveCapacity(room) }\n}"
            func lines(_ beside: Swift.String) -> [Text::Text.Line.Number] {
                Test::Test.Mutation.Source(text, file: "Side.swift", uses: .init([text, beside])).mutations.filter { $0.kind != .body }.map(\.position.line)
            }
            #expect(lines("struct Other {}") == [])
            #expect(Swift.Set(lines("struct Other { mutating func reserve(room: Int) { bytes.reserveCapacity(room) } }")) == [2])
        }

        @Test func `a condition on something else than a reservation is negated`() {
            func small(_ text: Swift.String) -> [Swift.String] {
                Test::Test.Mutation.Source("func a() { \(text) }", file: "Side.swift").mutations.filter { $0.kind == .condition }.map(\.change)
            }
            #expect(small("if b { reserveCapacity(1) }") == [])
            #expect(small("if b { if c { d.reserveCapacity(1) } }") == [])
            #expect(small("if b { unsafe d.reserveCapacity(1) }") == [])
            #expect(small("if b { c }") == ["`b` negated"])
            #expect(small("if b { c = d }") == ["`b` negated"])
            #expect(small("if b { let c = d }") == ["`b` negated"])
            #expect(small("if b { d.reserve(c) }") == ["`b` negated"])
        }
    }
#endif
