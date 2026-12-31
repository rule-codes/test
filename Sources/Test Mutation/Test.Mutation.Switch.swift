#if Mutation
    public import Test

    extension Test.Mutation {
        public enum Switch {}
    }

    extension Test.Mutation.Switch {
        public static let variable = "TEST_MUTATION"

        public static let file = "Test Mutation Switch.swift"

        static let function = "__testMutation"

        public static let source = """
            @_silgen_name("getenv")
            nonisolated private func __testMutationVariable(_ name: Swift.UnsafePointer<Swift.CChar>) -> Swift.UnsafePointer<Swift.CChar>?

            nonisolated private let __testMutationNumber: Swift.Int = {
                guard let text = __testMutationVariable("\(variable)") else { return -1 }
                return Swift.Int(Swift.String(cString: text)) ?? -1
            }()

            @usableFromInline nonisolated func __testMutation(_ number: Swift.Int) -> Swift.Bool { number == __testMutationNumber }

            @usableFromInline nonisolated func __testMutation(_ number: Swift.Int, _ value: Swift.Bool) -> Swift.Bool {
                number == __testMutationNumber ? !value : value
            }

            """

        public static func manifest(_ text: Swift.String) -> Swift.String {
            let parts = text.split(separator: ".treatAllWarnings(as: .error)", omittingEmptySubsequences: false)
            return (parts.prefix(1) + parts.dropFirst().map { $0.first == "," ? $0.dropFirst() : $0 }).joined()
        }
    }
#endif
