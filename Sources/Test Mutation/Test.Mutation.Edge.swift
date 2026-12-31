#if Mutation
    internal import SwiftSyntax
    internal import Test

    extension Test.Mutation {
        struct Edge: Sendable, Hashable {
            var declared: [Swift.String: Swift.Int] = [:]
            var ends: [Swift.String: Swift.Set<Swift.String>] = [:]
            var readers: [Swift.String: Swift.String] = [:]
            var speeders: [Swift.String: [Swift.String]] = [:]
        }
    }

    extension Test.Mutation.Edge {
        mutating func merge(_ other: Self) {
            declared.merge(other.declared, uniquingKeysWith: &+)
            ends.merge(other.ends) { $0.union($1) }
            readers.merge(other.readers) { first, _ in first }
            speeders.merge(other.speeders) { first, _ in first }
        }

        mutating func add(_ name: Swift.String) { declared[name, default: 0] &+= 1 }

        mutating func add(_ binding: PatternBindingSyntax) {
            guard let name = binding.pattern.as(IdentifierPatternSyntax.self)?.identifier.text, let type = binding.typeAnnotation?.type else { return }
            if type.is(ArrayTypeSyntax.self) {
                ends[name] = ["\(name).count", "\(name).endIndex"]
            } else if Self.isSpan(type.trimmedDescription), let count = Self.count(binding) {
                ends[name] = ["\(name).count", count]
            }
        }

        mutating func add(_ function: FunctionDeclSyntax) {
            add(function.name.text)
            let parameters = function.signature.parameterClause.parameters
            if function.name.text.hasPrefix("reserve"), let body = function.body, isSpeed(body.statements) {
                speeders[function.name.text] = parameters.map(\.firstName.text)
            }
            guard let parameter = parameters.first, parameters.count == 1, let items = function.body?.statements, items.count == 1,
                let value = items.first.flatMap(Self.value), let read = Self.read(value), read.place == (parameter.secondName ?? parameter.firstName).text
            else { return }
            readers[function.name.text] = read.base
        }

        func isSpeed(_ statements: CodeBlockItemListSyntax) -> Swift.Bool {
            !statements.isEmpty
                && statements.allSatisfy { item in
                    guard let expression = Test.Mutation.Visitor.expression(item) else { return false }
                    if let call = expression.as(UnsafeExprSyntax.self)?.expression.as(FunctionCallExprSyntax.self) ?? expression.as(FunctionCallExprSyntax.self) { return isSpeed(call) }
                    guard let choice = expression.as(IfExprSyntax.self) else { return false }
                    return isSpeed(choice)
                }
        }

        func isSpeed(_ choice: IfExprSyntax) -> Swift.Bool { choice.elseBody == nil && isSpeed(choice.body.statements) }

        func isSpeed(_ call: FunctionCallExprSyntax) -> Swift.Bool {
            if Test.Mutation.Visitor.isSpeed(call) { return true }
            let name = Test.Mutation.Visitor.name(call)
            guard declared[name] == 1, let labels = speeders[name] else { return false }
            return call.trailingClosure == nil && call.arguments.map({ $0.label?.text ?? "_" }) == labels
        }

        func isCaught(_ node: InfixOperatorExprSyntax, _ sign: Swift.String) -> Swift.Bool {
            guard sign == "<" || sign == ">" else { return false }
            let place = (sign == "<" ? node.leftOperand : node.rightOperand).trimmedDescription
            let end = (sign == "<" ? node.rightOperand : node.leftOperand).trimmedDescription
            return Self.later(than: Syntax(node))?.contains { traps($0, at: place, end) } == true
        }

        private func traps(_ condition: ExprSyntax, at place: Swift.String, _ end: Swift.String) -> Swift.Bool {
            var base: Swift.String?
            if let read = Self.read(condition), read.place == place {
                base = read.base
            } else if let call = Self.first(condition).as(FunctionCallExprSyntax.self), let given = call.arguments.first, call.arguments.count == 1,
                call.trailingClosure == nil, given.expression.trimmedDescription == place, given.expression.is(DeclReferenceExprSyntax.self),
                let name = call.calledExpression.as(DeclReferenceExprSyntax.self)?.baseName.text, declared[name] == 1
            {
                base = readers[name]
            }
            guard let base, declared[base] == 1, let known = ends[base], known.contains(end) else { return false }
            return end.hasPrefix("\(base).") || declared[end] == 1
        }

        private static func later(than node: Syntax) -> [ExprSyntax]? {
            node.parent.flatMap { later(than: node, in: $0) }
        }

        private static func later(than node: Syntax, in outer: Syntax) -> [ExprSyntax]? {
            if let both = outer.as(InfixOperatorExprSyntax.self), both.operator.trimmedDescription == "&&" {
                return later(than: outer).map { both.leftOperand.id == node.id ? [both.rightOperand] + $0 : $0 }
            }
            if let call = outer.as(FunctionCallExprSyntax.self) { return Test.Mutation.Visitor.name(call) == "precondition" ? [] : nil }
            let isWrapped = outer.as(TupleExprSyntax.self)?.elements.count == 1 || outer.is(LabeledExprSyntax.self) || outer.is(LabeledExprListSyntax.self)
            return isWrapped ? later(than: outer) : nil
        }

        private static func read(_ expression: ExprSyntax) -> (base: Swift.String, place: Swift.String)? {
            guard let node = first(expression).as(SubscriptCallExprSyntax.self), let base = node.calledExpression.as(DeclReferenceExprSyntax.self),
                let place = node.arguments.first, node.arguments.count == 1, place.label == nil, node.trailingClosure == nil,
                let name = place.expression.as(DeclReferenceExprSyntax.self)
            else { return nil }
            return (base.baseName.text, name.baseName.text)
        }

        private static func first(_ expression: ExprSyntax) -> ExprSyntax {
            if let node = expression.as(SequenceExprSyntax.self), let left = node.elements.first { return first(left) }
            if let node = expression.as(InfixOperatorExprSyntax.self) { return first(node.leftOperand) }
            if let node = expression.as(PrefixOperatorExprSyntax.self) { return first(node.expression) }
            if let node = expression.as(UnsafeExprSyntax.self) { return first(node.expression) }
            if let node = expression.as(TupleExprSyntax.self), let only = node.elements.first, node.elements.count == 1 { return first(only.expression) }
            return expression
        }

        private static func value(_ item: CodeBlockItemSyntax) -> ExprSyntax? {
            if case .stmt(let statement) = item.item, let leaving = statement.as(ReturnStmtSyntax.self) { return leaving.expression }
            return Test.Mutation.Visitor.expression(item)
        }

        private static func isSpan(_ type: Swift.String) -> Swift.Bool { type.hasPrefix("Swift::Span<") || type.hasPrefix("Swift.Span<") }

        private static func count(_ binding: PatternBindingSyntax) -> Swift.String? {
            let items: CodeBlockItemListSyntax
            switch binding.accessorBlock?.accessors {
            case .getter(let statements): items = statements

            case .accessors(let accessors):
                guard accessors.count == 1, let body = accessors.first?.body else { return nil }
                items = body.statements

            case nil: return nil
            }
            guard let last = items.last.flatMap(value).map(first) else { return nil }
            if items.count == 1 { return count(last) }
            guard items.count == 2, case .decl(let declaration)? = items.first?.item, let variable = declaration.as(VariableDeclSyntax.self),
                variable.bindingSpecifier.tokenKind == .keyword(.let), let only = variable.bindings.first, variable.bindings.count == 1,
                let made = only.initializer?.value, let call = last.as(FunctionCallExprSyntax.self), call.calledExpression.trimmedDescription == "_overrideLifetime",
                call.arguments.first?.expression.trimmedDescription == only.pattern.trimmedDescription
            else { return nil }
            return count(first(made))
        }

        private static func count(_ expression: ExprSyntax) -> Swift.String? {
            guard let call = expression.as(FunctionCallExprSyntax.self), ["Swift::Span", "Swift.Span"].contains(call.calledExpression.trimmedDescription),
                call.arguments.map({ $0.label?.text }) == ["_unsafeStart", "count"]
            else { return nil }
            return call.arguments.last?.expression.as(DeclReferenceExprSyntax.self)?.baseName.text
        }
    }
#endif
