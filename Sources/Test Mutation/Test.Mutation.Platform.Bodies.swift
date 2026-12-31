#if Mutation
    internal import SwiftOperators
    internal import SwiftParser
    internal import SwiftSyntax
    public import Test

    extension Test.Mutation.Platform {
        public func runs(_ text: Swift.String) -> Swift.Bool {
            let bodies = Bodies(compiled)
            bodies.walk(OperatorTable.standardOperators.foldAll(Parser.parse(source: text)) { _ in })
            return bodies.isFound
        }

        private final class Bodies: SyntaxVisitor {
            var isFound = false
            let clauses: (IfConfigDeclSyntax) -> [IfConfigClauseSyntax]

            init(_ clauses: @escaping (IfConfigDeclSyntax) -> [IfConfigClauseSyntax]) {
                self.clauses = clauses
                super.init(viewMode: .sourceAccurate)
            }

            override func visit(_ node: IfConfigDeclSyntax) -> SyntaxVisitorContinueKind {
                for clause in clauses(node) { if let elements = clause.elements { walk(elements) } }
                return .skipChildren
            }

            override func visit(_: MacroExpansionDeclSyntax) -> SyntaxVisitorContinueKind { .skipChildren }
            override func visit(_: AttributeSyntax) -> SyntaxVisitorContinueKind { .skipChildren }

            override func visit(_: CodeBlockSyntax) -> SyntaxVisitorContinueKind { found() }
            override func visit(_: ClosureExprSyntax) -> SyntaxVisitorContinueKind { found() }

            override func visit(_ node: AccessorBlockSyntax) -> SyntaxVisitorContinueKind {
                if case .getter = node.accessors { return found() }
                return .visitChildren
            }

            private func found() -> SyntaxVisitorContinueKind {
                isFound = true
                return .skipChildren
            }
        }
    }
#endif
