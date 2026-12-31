#if Mutation
    internal import SwiftSyntax
    internal import Test

    extension Test.Mutation.Uses {
        final class Visitor: SyntaxVisitor {
            var uses = Test.Mutation.Uses()
            private var depth = 0
            private var within: [Test.Mutation.Uses.Caller] = []
            private var hidden: [Swift.String] = []
            private let asides: [Swift.String: [Swift.Bool]]
            private let errors: Test.Mutation.Errors

            init(asides: [Swift.String: [Swift.Bool]] = [:], errors: Test.Mutation.Errors = .init()) {
                self.asides = asides
                self.errors = errors
                super.init(viewMode: .sourceAccurate)
            }

            override func visit(_ node: FunctionCallExprSyntax) -> SyntaxVisitorContinueKind {
                if let name = node.calledExpression.as(DeclReferenceExprSyntax.self)?.baseName.text, let taken = asides[name],
                    taken.count == node.arguments.count, node.trailingClosure == nil
                {
                    walk(node.calledExpression)
                    for (argument, isAside) in zip(node.arguments, taken) {
                        if isAside { depth += 1 }
                        walk(argument)
                        if isAside { depth -= 1 }
                    }
                    return .skipChildren
                }
                guard Test.Mutation.Visitor.isSpeed(node) else { return .visitChildren }
                walk(node.calledExpression)
                depth += 1
                walk(node.arguments)
                depth -= 1
                return .skipChildren
            }

            override func visit(_ node: LabeledExprSyntax) -> SyntaxVisitorContinueKind {
                guard node.label?.text == "debugDescription" else { return .visitChildren }
                depth += 1
                walk(node.expression)
                depth -= 1
                return .skipChildren
            }

            override func visit(_ node: DeclReferenceExprSyntax) -> SyntaxVisitorContinueKind {
                if hidden.contains(node.baseName.text) { return .visitChildren }
                uses.callers[node.baseName.text, default: []].insert(within.first { $0 == .hash } ?? within.last { $0 != .other } ?? .other)
                if depth > 0 { uses.aside.insert(node.baseName.text) } else { uses.others.insert(node.baseName.text) }
                return .visitChildren
            }

            override func visit(_ node: VariableDeclSyntax) -> SyntaxVisitorContinueKind {
                hidden.append(Test.Mutation.Declaration.isPrivate(node) ? Test.Mutation.Declaration.name(of: node) ?? "" : "")
                if errors.isText(Syntax(node)) { depth += 1 }
                return .visitChildren
            }

            override func visitPost(_ node: VariableDeclSyntax) {
                _ = hidden.popLast()
                if errors.isText(Syntax(node)) { depth -= 1 }
            }

            override func visit(_ node: PatternBindingSyntax) -> SyntaxVisitorContinueKind {
                uses.edge.add(node)
                return .visitChildren
            }

            override func visit(_ node: IdentifierPatternSyntax) -> SyntaxVisitorContinueKind {
                uses.edge.add(node.identifier.text)
                return .visitChildren
            }

            override func visit(_ node: FunctionParameterSyntax) -> SyntaxVisitorContinueKind {
                uses.edge.add((node.secondName ?? node.firstName).text)
                return .visitChildren
            }

            override func visit(_ node: ClosureParameterSyntax) -> SyntaxVisitorContinueKind {
                uses.edge.add((node.secondName ?? node.firstName).text)
                return .visitChildren
            }

            override func visit(_ node: ClosureShorthandParameterSyntax) -> SyntaxVisitorContinueKind {
                uses.edge.add(node.name.text)
                return .visitChildren
            }

            override func visit(_ node: FunctionDeclSyntax) -> SyntaxVisitorContinueKind {
                uses.edge.add(node)
                let name = node.name.text
                let takesHasher = Test.Mutation.Owner.takesHasher(node)
                if takesHasher, node.body != nil, !Test.Mutation.Declaration.isShared(node) { uses.hashers.insert(name) } else { uses.shared.insert(name) }
                within.append(Test.Mutation.Owner.isHash(node) ? .hash : takesHasher ? .function(name) : .other)
                hidden.append(Test.Mutation.Declaration.isPrivate(node) ? name : "")
                if errors.isText(Syntax(node)) { depth += 1 }
                return .visitChildren
            }

            override func visitPost(_ node: FunctionDeclSyntax) {
                _ = within.popLast()
                _ = hidden.popLast()
                if errors.isText(Syntax(node)) { depth -= 1 }
            }

            override func visit(_ node: OptionalBindingConditionSyntax) -> SyntaxVisitorContinueKind {
                if node.initializer == nil { uses.others.insert(node.pattern.trimmedDescription) }
                return .visitChildren
            }
        }
    }
#endif
