import Test_Standard_Library_Integration
import Testing

extension Bool {
    @Suite struct `Bool Tests` {
        @Suite struct Unit {}
    }
}

extension Bool.`Bool Tests`.Unit {
    @Test
    func `Bool allCases has two elements`() {
        #expect(Bool.allCases.count == 2)
        #expect(Bool.allCases.contains(true))
        #expect(Bool.allCases.contains(false))
    }

    @Test
    func `Bool 2-tuple has 4 combinations`() {
        let cases = [(Bool, Bool)].allCases
        #expect(cases.count == 4)
    }

    @Test
    func `Bool 3-tuple has 8 combinations`() {
        let cases = [(Bool, Bool, Bool)].allCases
        #expect(cases.count == 8)
    }

    @Test
    func `Bool 4-tuple has 16 combinations`() {
        let cases = [(Bool, Bool, Bool, Bool)].allCases
        #expect(cases.count == 16)
    }

    @Test
    func `Bool 5-tuple has 32 combinations`() {
        let cases = [(Bool, Bool, Bool, Bool, Bool)].allCases
        #expect(cases.count == 32)
    }

    @Test
    func `Bool 6-tuple has 64 combinations`() {
        let cases = [(Bool, Bool, Bool, Bool, Bool, Bool)].allCases
        #expect(cases.count == 64)
    }
}
