#if Mutation
    internal import Path
    internal import Source_Identity
    internal import SwiftSyntax
    internal import Text
    internal import Test
    internal import Test_Coverage

    extension Test.Mutation {
        final class Visitor: SyntaxVisitor {
            let file: Path::Path
            let converter: SourceLocationConverter
            let uses: Test.Mutation.Uses
            let own: Test.Mutation.Uses
            let platform: Test.Mutation.Platform
            let leaving: Swift.Set<Swift.String>
            var mutations: [Test.Mutation] = []
            var seen: [Swift.String: Swift.Int] = [:]

            init(file: Path::Path, converter: SourceLocationConverter, uses: Test.Mutation.Uses, own: Test.Mutation.Uses, platform: Test.Mutation.Platform, leaving: Swift.Set<Swift.String>) {
                self.file = file
                self.uses = uses
                self.own = own
                self.platform = platform
                self.leaving = leaving
                self.converter = converter
                super.init(viewMode: .sourceAccurate)
            }

            override func visit(_: MacroExpansionExprSyntax) -> SyntaxVisitorContinueKind { .skipChildren }
            override func visit(_: MacroExpansionDeclSyntax) -> SyntaxVisitorContinueKind { .skipChildren }
            override func visit(_: AttributeSyntax) -> SyntaxVisitorContinueKind { .skipChildren }
            override func visit(_: FunctionParameterClauseSyntax) -> SyntaxVisitorContinueKind { .skipChildren }

            override func visit(_ node: IfExprSyntax) -> SyntaxVisitorContinueKind { uses.edge.isSpeed(node) ? .skipChildren : .visitChildren }

            override func visit(_ node: FunctionCallExprSyntax) -> SyntaxVisitorContinueKind {
                if Self.name(node) == "precondition" {
                    if let condition = node.arguments.first { walk(condition) }
                    return .skipChildren
                }
                return Self.asserts.contains(Self.name(node)) || Self.traps.contains(Self.name(node)) || uses.edge.isSpeed(node)
                    ? .skipChildren : .visitChildren
            }

            override func visit(_ node: IfConfigDeclSyntax) -> SyntaxVisitorContinueKind {
                for clause in platform.compiled(node) where !Self.isDebugOnly(clause) {
                    if let elements = clause.elements { walk(elements) }
                }
                return .skipChildren
            }

            override func visit(_ node: InfixOperatorExprSyntax) -> SyntaxVisitorContinueKind {
                if let sign = node.operator.as(BinaryOperatorExprSyntax.self)?.operator.text, let shifted = Self.shifted[sign],
                    !Self.isSame(node, sign), !uses.edge.isCaught(node, sign)
                {
                    let (left, right) = (Self.span(node.leftOperand), Self.span(node.rightOperand))
                    add(
                        .comparison,
                        at: node,
                        change: "`\(Self.shown(node))`: \(sign) became \(shifted)",
                        pieces: [
                            .text("(\(Test.Mutation.Switch.function)("), .number, .text(") ? "), .source(left), .text(" \(shifted) "), .source(right),
                            .text(" : "), .source(Self.span(node)), .text(")"),
                        ]
                    )
                }
                return .visitChildren
            }

            override func visit(_ node: ConditionElementSyntax) -> SyntaxVisitorContinueKind {
                if case .expression(let expression) = node.condition { negate(expression) }
                return .visitChildren
            }

            override func visit(_ node: RepeatStmtSyntax) -> SyntaxVisitorContinueKind {
                negate(node.condition)
                return .visitChildren
            }

            override func visit(_ node: TernaryExprSyntax) -> SyntaxVisitorContinueKind {
                negate(node.condition)
                return .visitChildren
            }

            override func visit(_ node: WhereClauseSyntax) -> SyntaxVisitorContinueKind {
                negate(node.condition)
                return .visitChildren
            }

            override func visit(_ node: ReturnStmtSyntax) -> SyntaxVisitorContinueKind {
                if let expression = node.expression, let fallback = Test.Mutation.Owner(of: node)?.fallback(for: expression),
                    !Test.Mutation.Declaration.isEstimate(around: node, fallback)
                {
                    add(
                        .result,
                        at: node,
                        change: "`\(Self.shown(node))` returned \(fallback)",
                        pieces: Self.leave(fallback) + [.source(Self.span(node))]
                    )
                }
                return .visitChildren
            }

            override func visit(_ node: CodeBlockItemSyntax) -> SyntaxVisitorContinueKind {
                guard let expression = Self.expression(node) else { return .visitChildren }
                if let call = Self.call(expression), !leaving.contains(call.calledExpression.trimmedDescription), !uses.edge.isSpeed(call), !node.isValue, !node.isElement {
                    switch Test.Mutation.Owner(of: node, in: uses) {
                    case .hash?, nil: break

                    default:
                        add(
                            .call,
                            at: node.item,
                            change: "`\(Self.shown(node.item))` deleted",
                            pieces: [.text("if !\(Test.Mutation.Switch.function)("), .number, .text(") { "), .source(Self.span(expression)), .text(" }")]
                        )
                    }
                }
                return .visitChildren
            }

            override func visit(_ node: FunctionDeclSyntax) -> SyntaxVisitorContinueKind {
                if let body = node.body { enter(Syntax(node), Syntax(body), body.leftBrace, body.statements) }
                return .visitChildren
            }

            override func visit(_ node: InitializerDeclSyntax) -> SyntaxVisitorContinueKind {
                if node.optionalMark != nil, let body = node.body { enter(Syntax(node), Syntax(body), body.leftBrace, body.statements) }
                return .visitChildren
            }

            override func visit(_ node: AccessorDeclSyntax) -> SyntaxVisitorContinueKind {
                if [.keyword(.get), .keyword(.set)].contains(node.accessorSpecifier.tokenKind), let body = node.body {
                    enter(Syntax(node), Syntax(body), body.leftBrace, body.statements)
                }
                return .visitChildren
            }

            override func visit(_ node: AccessorBlockSyntax) -> SyntaxVisitorContinueKind {
                if case .getter(let statements) = node.accessors { enter(Syntax(node), Syntax(node), node.leftBrace, statements) }
                return .visitChildren
            }
        }
    }
#endif
