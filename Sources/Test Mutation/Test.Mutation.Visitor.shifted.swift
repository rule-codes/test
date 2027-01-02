#if Mutation
    internal import Path
    internal import Source_Identity
    internal import SwiftSyntax
    internal import Test
    internal import Text
    internal import Test_Coverage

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

        private func lines(of node: Syntax) -> Swift.ClosedRange<Text::Text.Line.Number> {
            let first = Text::Text.Line.Number(Swift.UInt(converter.location(for: node.positionAfterSkippingLeadingTrivia).line))
            return first...Swift.max(first, Text::Text.Line.Number(Swift.UInt(converter.location(for: node.endPositionBeforeTrailingTrivia).line)))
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
                    position: .init(counting: start.line, start.column),
                    last: .init(Swift.UInt(converter.location(for: node.endPositionBeforeTrailingTrivia).line)),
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
