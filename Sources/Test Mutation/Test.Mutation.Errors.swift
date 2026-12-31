#if Mutation
    internal import SwiftSyntax
    internal import Test

    extension Test.Mutation {
        struct Errors: Sendable, Hashable {
            private var types: Swift.Set<Swift.String> = []
            private var streamed: Swift.Set<Swift.String> = []
        }
    }

    extension Test.Mutation.Errors {
        init(in trees: [Syntax]) {
            self.init()
            for tree in trees { gather(tree) }
        }

        private mutating func gather(_ node: Syntax) {
            if let inherited = node.asProtocol((any DeclGroupSyntax).self)?.inheritanceClause?.inheritedTypes {
                let type = Test.Mutation.Declaration.types(around: node).joined(separator: ".")
                let names = inherited.map(\.type.trimmedDescription)
                if names.contains(where: ["Error", "Swift.Error", "Swift::Error"].contains) { types.insert(type) }
                if names.contains(where: ["TextOutputStreamable", "Swift.TextOutputStreamable", "Swift::TextOutputStreamable"].contains) { streamed.insert(type) }
            }
            if node.is(CodeBlockSyntax.self) || node.is(AccessorBlockSyntax.self) { return }
            for child in node.children(viewMode: .sourceAccurate) { gather(child) }
        }

        func isText(_ node: Syntax) -> Swift.Bool {
            if types.isEmpty { return false }
            if let variable = node.as(VariableDeclSyntax.self) {
                guard let name = Test.Mutation.Declaration.name(of: variable), Test.Mutation.Visitor.texts.contains(name) else { return false }
                return types.contains(Test.Mutation.Declaration.types(around: node).joined(separator: "."))
            }
            guard let function = node.as(FunctionDeclSyntax.self), function.name.text == "write" else { return false }
            let parameters = function.signature.parameterClause.parameters
            guard parameters.count == 1, parameters.first?.firstName.text == "to", parameters.first?.type.trimmedDescription.hasPrefix("inout ") == true else { return false }
            let type = Test.Mutation.Declaration.types(around: node).joined(separator: ".")
            return types.contains(type) && streamed.contains(type)
        }
    }
#endif
