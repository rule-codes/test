#if Coverage || Mutation
    internal import SwiftSyntax
    internal import Test

    extension Test.Coverage {
        enum Endless {}
    }

    extension Test.Coverage.Endless {
        static func end(of item: CodeBlockItemSyntax) -> AbsolutePosition? {
            guard case .stmt(let statement) = item.item else { return nil }
            let labeled = statement.as(LabeledStmtSyntax.self)
            let label = labeled?.label.text
            let inner = labeled?.statement ?? statement
            if let loop = inner.as(WhileStmtSyntax.self) {
                guard loop.conditions.count == 1, case .expression(let condition)? = loop.conditions.first?.condition, isTrue(condition),
                    !Breaks.leave(loop.body, label: label, isLoop: true)
                else { return nil }
                return loop.endPositionBeforeTrailingTrivia
            }
            if let loop = inner.as(RepeatStmtSyntax.self) {
                guard isTrue(loop.condition), !Breaks.leave(loop.body, label: label, isLoop: true) else { return nil }
                return loop.body.endPositionBeforeTrailingTrivia
            }
            if let block = inner.as(DoStmtSyntax.self) {
                guard let last = block.body.statements.last, end(of: last) != nil, !Breaks.leave(block, label: label, isLoop: false),
                    block.catchClauses.allSatisfy({ $0.body.statements.last.map(leaves) ?? false })
                else { return nil }
                return block.endPositionBeforeTrailingTrivia
            }
            return nil
        }

        private static func isTrue(_ condition: ExprSyntax) -> Swift.Bool {
            condition.as(BooleanLiteralExprSyntax.self)?.literal.tokenKind == .keyword(.true)
        }

        private static func leaves(_ item: CodeBlockItemSyntax) -> Swift.Bool {
            if case .stmt(let statement) = item.item, statement.is(ReturnStmtSyntax.self) || statement.is(ThrowStmtSyntax.self) { return true }
            return end(of: item) != nil
        }
    }

    extension Test.Coverage.Endless {
        private final class Breaks: SyntaxVisitor {
            let label: Swift.String?
            let isLoop: Swift.Bool
            var depth = 0
            var found = false

            init(label: Swift.String?, isLoop: Swift.Bool) {
                self.label = label
                self.isLoop = isLoop
                super.init(viewMode: .sourceAccurate)
            }

            static func leave(_ body: some SyntaxProtocol, label: Swift.String?, isLoop: Swift.Bool) -> Swift.Bool {
                let breaks = Breaks(label: label, isLoop: isLoop)
                breaks.walk(body)
                return breaks.found
            }

            private func enter() -> SyntaxVisitorContinueKind {
                depth += 1
                return .visitChildren
            }

            override func visit(_ node: BreakStmtSyntax) -> SyntaxVisitorContinueKind {
                if let target = node.label?.text { found = found || target == label } else { found = found || isLoop && depth == 0 }
                return .skipChildren
            }

            override func visit(_: ClosureExprSyntax) -> SyntaxVisitorContinueKind { .skipChildren }
            override func visit(_: FunctionDeclSyntax) -> SyntaxVisitorContinueKind { .skipChildren }
            override func visit(_: WhileStmtSyntax) -> SyntaxVisitorContinueKind { enter() }
            override func visitPost(_: WhileStmtSyntax) { depth -= 1 }
            override func visit(_: RepeatStmtSyntax) -> SyntaxVisitorContinueKind { enter() }
            override func visitPost(_: RepeatStmtSyntax) { depth -= 1 }
            override func visit(_: ForStmtSyntax) -> SyntaxVisitorContinueKind { enter() }
            override func visitPost(_: ForStmtSyntax) { depth -= 1 }
            override func visit(_: SwitchExprSyntax) -> SyntaxVisitorContinueKind { enter() }
            override func visitPost(_: SwitchExprSyntax) { depth -= 1 }
        }
    }
#endif
