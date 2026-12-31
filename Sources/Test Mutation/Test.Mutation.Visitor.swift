#if Mutation
    internal import Path
    internal import Source_Identity
    internal import SwiftSyntax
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

    extension Test.Mutation.Visitor {
        static let shifted = ["<": "<=", "<=": "<", ">": ">=", ">=": ">", "==": "!=", "!=": "=="]

        static let traps: Swift.Set<Swift.String> = ["fatalError", "preconditionFailure"]

        static let asserts: Swift.Set<Swift.String> = ["assert", "assertionFailure"]

        static func isSpeed(_ node: FunctionCallExprSyntax) -> Swift.Bool {
            let label = node.arguments.first?.label?.text
            return name(node) == "reserveCapacity" || name(node) == "reserve" && ["minimum", "minimumCapacity", "capacity"].contains(label)
        }

        static func isDebugOnly(_ clause: IfConfigClauseSyntax) -> Swift.Bool {
            guard let condition = clause.condition?.trimmedDescription else { return false }
            return condition.contains("DEBUG") && !condition.contains("!DEBUG")
        }

        static func isSame(_ node: InfixOperatorExprSyntax, _ sign: Swift.String) -> Swift.Bool {
            guard ["<", "<=", ">", ">="].contains(sign) else { return false }
            let operands = [node.leftOperand.trimmedDescription, node.rightOperand.trimmedDescription]
            if isTrapped(Syntax(node)) { return operands.contains { ["0x80", "128"].contains($0) } }
            return !isGuarded(Syntax(node)) || operands.contains { ["0", ".zero", "0x80", "128"].contains($0) }
        }

        private static func isGuarded(_ node: Syntax) -> Swift.Bool {
            var current = node.parent
            while let node = current, !node.is(CodeBlockItemSyntax.self), !node.is(ClosureExprSyntax.self) {
                if node.is(ConditionElementListSyntax.self) { return node.parent?.is(GuardStmtSyntax.self) == true }
                current = node.parent
            }
            return false
        }

        private static func isTrapped(_ node: Syntax) -> Swift.Bool {
            var current = node.parent
            while let node = current, !node.is(CodeBlockItemSyntax.self) {
                if let call = node.as(FunctionCallExprSyntax.self), name(call) == "precondition" { return true }
                current = node.parent
            }
            return false
        }

        static let texts: Swift.Set<Swift.String> = ["description", "debugDescription", "errorDescription"]

        static func span(_ node: some SyntaxProtocol) -> Swift.Range<Swift.Int> {
            span(node.positionAfterSkippingLeadingTrivia.utf8Offset, node.endPositionBeforeTrailingTrivia.utf8Offset)
        }

        private static func span(_ start: Swift.Int, _ end: Swift.Int) -> Swift.Range<Swift.Int> { start < end ? start..<end : start..<start }

        static func shown(_ node: some SyntaxProtocol) -> Swift.String {
            let text = node.trimmedDescription.split(whereSeparator: \.isWhitespace).joined(separator: " ")
            return text.count > 80 ? "\(text.prefix(80))…" : text
        }

        static func leave(_ value: Swift.String?) -> [Test.Mutation.Piece] {
            [.text("if \(Test.Mutation.Switch.function)("), .number, .text(") { return\(value.map { " \($0)" } ?? "") }; ")]
        }

        static func expression(_ item: CodeBlockItemSyntax) -> ExprSyntax? {
            switch item.item {
            case .expr(let expression): expression
            case .stmt(let statement): statement.as(ExpressionStmtSyntax.self)?.expression
            case .decl: nil
            }
        }

        static func call(_ expression: ExprSyntax) -> FunctionCallExprSyntax? {
            if let node = expression.as(TryExprSyntax.self) { return call(node.expression) }
            if let node = expression.as(AwaitExprSyntax.self) { return call(node.expression) }
            guard let node = expression.as(FunctionCallExprSyntax.self) else { return nil }
            let isLeft = isTrap(node) || asserts.contains(name(node)) || isSpeed(node) || name(node) == "init"
            return isLeft ? nil : node
        }

        static func name(_ node: FunctionCallExprSyntax) -> Swift.String {
            node.calledExpression.as(MemberAccessExprSyntax.self)?.declName.baseName.text
                ?? node.calledExpression.as(DeclReferenceExprSyntax.self)?.baseName.text ?? node.calledExpression.trimmedDescription
        }

        static func isTrap(_ node: FunctionCallExprSyntax) -> Swift.Bool { traps.contains(name(node)) }

        static func isStatement(_ expression: ExprSyntax) -> Swift.Bool {
            if let call = expression.as(FunctionCallExprSyntax.self), isTrap(call) { return true }
            guard expression.is(IfExprSyntax.self) || expression.is(SwitchExprSyntax.self) else { return false }
            return returns(Syntax(expression))
        }

        static func returns(_ node: Syntax) -> Swift.Bool {
            if node.is(ReturnStmtSyntax.self) { return true }
            if node.is(ClosureExprSyntax.self) || node.is(FunctionDeclSyntax.self) { return false }
            return node.children(viewMode: .sourceAccurate).contains(where: returns)
        }

        func negate(_ expression: ExprSyntax) {
            guard !expression.is(BooleanLiteralExprSyntax.self) else { return }
            add(
                .condition,
                at: expression,
                change: "`\(Self.shown(expression))` negated",
                pieces: [.text("\(Test.Mutation.Switch.function)("), .number, .text(", "), .source(Self.span(expression)), .text(")")]
            )
        }

        func enter(_ declaration: Syntax, _ body: Syntax, _ brace: TokenSyntax, _ statements: CodeBlockItemListSyntax) {
            guard let owner = Test.Mutation.Owner(declared: declaration, in: uses), let first = statements.first else { return }
            let only = statements.count == 1 ? Self.expression(first).flatMap { Self.isStatement($0) ? nil : $0 } : nil
            let inner = Self.span(brace.endPositionBeforeTrailingTrivia.utf8Offset, body.endPositionBeforeTrailingTrivia.utf8Offset)
            let left: Swift.String?
            var rest: [Test.Mutation.Piece] = [.source(inner)]
            switch owner {
            case .closure, .hash: return
            case .nothing: left = nil

            case .failable:
                left = "nil"

            case .value:
                guard let fallback = owner.fallback(for: only), !Test.Mutation.Declaration.isEstimate(around: declaration, fallback) else { return }
                left = fallback
                if let only {
                    let start = Self.span(only).lowerBound
                    rest = [.source(Self.span(inner.lowerBound, start)), .text("return "), .source(Self.span(start, inner.upperBound))]
                    add(
                        .result,
                        at: only,
                        change: "`\(Self.shown(only))` returned \(fallback)",
                        pieces: Self.leave(fallback) + [.text("return "), .source(Self.span(only))]
                    )
                }
            }
            add(
                .body,
                at: body,
                change: "the whole body \(left.map { "returned \($0)" } ?? "deleted")",
                pieces: [.text("{ ")] + Self.leave(left) + rest
            )
        }

        private func lines(of node: Syntax) -> Swift.ClosedRange<Swift.Int> {
            let first = converter.location(for: node.positionAfterSkippingLeadingTrivia).line
            return first...Swift.max(first, converter.location(for: node.endPositionBeforeTrailingTrivia).line)
        }

        func add(_ kind: Test.Mutation.Kind, at node: some SyntaxProtocol, change: Swift.String, pieces: [Test.Mutation.Piece]) {
            let start = converter.location(for: node.positionAfterSkippingLeadingTrivia)
            let declaration = Test.Mutation.Declaration(holding: node)
            if let names = declaration?.names, names.contains(where: Self.texts.contains) { return }
            if Test.Mutation.Declaration.isAside(around: node, in: uses, own: own) { return }
            let held = [file.description, declaration?.path.joined(separator: ".") ?? "", declaration?.tokens ?? "", kind.spelled, change]
                .joined(separator: "\n")
            let ordinal = seen[held, default: 0]
            seen[held] = ordinal &+ 1
            mutations.append(
                .init(
                    kind: kind,
                    file: file,
                    position: .init(line: start.line, column: start.column),
                    last: converter.location(for: node.endPositionBeforeTrailingTrivia).line,
                    declared: declaration.map { lines(of: $0.node) },
                    change: change,
                    isPublic: declaration?.isPublic ?? false,
                    identity: .init([file.description, declaration?.title ?? "", kind.spelled], code: [held, "\(ordinal)"]),
                    span: Self.span(node),
                    pieces: pieces
                )
            )
        }
    }
#endif
