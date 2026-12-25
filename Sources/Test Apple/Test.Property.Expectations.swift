#if Property
    internal import Test

    extension Test::Test.Property {
        struct Expectations: Swift.Error {
            let issues: [Swift.String]
        }
    }

    extension Test::Test.Property.Expectations: Swift.CustomStringConvertible {
        var description: Swift.String { issues.joined(separator: "\n") }
    }
#endif
