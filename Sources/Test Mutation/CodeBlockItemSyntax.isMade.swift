#if Mutation
    internal import SwiftSyntax
    internal import Test

    extension CodeBlockItemSyntax {
        var isElement: Swift.Bool {
            let list = parent?.as(CodeBlockItemListSyntax.self)
            if list?.contains(where: { Test.Mutation.Visitor.expression($0).map(Self.isMade) == true }) == true { return true }
            let owner = list?.parent?.as(CodeBlockSyntax.self)?.parent ?? list?.parent
            guard let owner, !owner.is(ClosureExprSyntax.self) else { return false }
            if let declared = Test.Mutation.Owner(declared: owner) {
                if case .value(_, isBuilt: true) = declared { return true }
                return false
            }
            return sequence(first: owner, next: \.parent).lazy.compactMap { $0.as(Self.self) }.first?.isElement == true
        }

        private static func isMade(_ expression: ExprSyntax) -> Swift.Bool {
            if let node = expression.as(TryExprSyntax.self) { return isMade(node.expression) }
            if let node = expression.as(AwaitExprSyntax.self) { return isMade(node.expression) }
            if expression.is(StringLiteralExprSyntax.self) || expression.is(DeclReferenceExprSyntax.self) || expression.is(MemberAccessExprSyntax.self) { return true }
            var current = expression.as(FunctionCallExprSyntax.self)
            while let call = current {
                let called = call.calledExpression.as(GenericSpecializationExprSyntax.self)?.expression ?? call.calledExpression
                let member = called.as(MemberAccessExprSyntax.self)
                if (member?.declName ?? called.as(DeclReferenceExprSyntax.self))?.baseName.text.first?.isUppercase == true { return true }
                current = member?.base?.as(FunctionCallExprSyntax.self)
            }
            return false
        }
    }
#endif
