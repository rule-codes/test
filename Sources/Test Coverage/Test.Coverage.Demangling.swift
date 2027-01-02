#if Coverage || Mutation
    public import Test

    extension Test.Coverage {
        public struct Demangling: Sendable {
            let kind: Swift.Substring
            var children: [Self] = []
            var text: Swift.Substring = ""
        }
    }

    extension Test.Coverage.Demangling {
        public static func exceptions(_ output: Swift.String) -> [Swift.String: Test.Coverage.Exception] {
            var found: [Swift.String: Test.Coverage.Exception] = [:]
            let written = output.split(separator: "\n")
            var lines = written[...]
            while let line = lines.popFirst() {
                guard line.hasPrefix("Demangling for ") else { continue }
                if let exception = Self(taking: &lines)?.exception { found[Swift.String(line.dropFirst("Demangling for ".count))] = exception }
            }
            return found
        }

        private init?(taking lines: inout Swift.ArraySlice<Swift.Substring>, below parent: Swift.Int = -1) {
            guard let line = lines.first else { return nil }
            let indent = line.prefix { $0 == " " }.count
            let written = line.dropFirst(indent)
            guard indent > parent, written.hasPrefix("kind=") else { return nil }
            lines = lines.dropFirst()
            let fields = written.dropFirst("kind=".count)
            kind = fields.prefix { $0 != "," }
            if let quoted = fields.split(separator: "text=\"", maxSplits: 1, omittingEmptySubsequences: false).dropFirst().first { text = quoted.dropLast() }
            while let child = Self(taking: &lines, below: indent) { children.append(child) }
        }

        private var exception: Test.Coverage.Exception? {
            if let own = signature { return own }
            for child in children where child.kind != "Type" {
                if let outer = child.exception { return outer }
            }
            return nil
        }

        private var signature: Test.Coverage.Exception? {
            guard let type = children.first(where: { $0.kind == "Type" }) else { return nil }
            switch kind {
            case "Variable":
                return type.never ? .returnsNever : nil

            case "Function", "ExplicitClosure", "ImplicitClosure", "Subscript", "Allocator", "Constructor":
                guard let function = type.function else { return nil }
                if function.children.contains(where: { $0.kind == "ReturnType" && $0.children.contains(where: \.never) }) {
                    return .returnsNever
                }
                let parameters = function.children.first { $0.kind == "ArgumentTuple" }?.children.first?.unwrapped
                guard let parameters else { return nil }
                if kind == "ImplicitClosure", parameters.unboundedRange { return .unboundedSlice }
                if parameters.never { return .takesNever }
                guard let tuple = parameters.children.first, tuple.kind == "Tuple" else { return nil }
                return tuple.children.contains { $0.children.contains(where: \.never) } ? .takesNever : nil

            default:
                return nil
            }
        }

        private var function: Self? {
            if kind.hasSuffix("FunctionType") { return self }
            if kind == "DependentGenericType" { return children.last?.function }
            return kind == "Type" ? children.first?.function : nil
        }

        private var unwrapped: Self {
            guard kind == "Type", let inner = children.first,
                ["Owned", "Shared", "InOut", "Sending", "Isolated"].contains(inner.kind),
                let wrapped = inner.children.first
            else { return self }
            return Self(kind: "Type", children: wrapped.kind == "Type" ? wrapped.children : [wrapped])
        }

        private var never: Swift.Bool { standard("Never") }

        private var unboundedRange: Swift.Bool { standard("UnboundedRange_") }

        private func standard(_ name: Swift.Substring) -> Swift.Bool {
            guard kind == "Type", let type = unwrapped.children.first, type.kind == "Enum" else { return false }
            return type.children.map(\.text) == ["Swift", name]
        }
    }

    extension Test.Coverage.Demangling: Swift.Equatable {}
    extension Test.Coverage.Demangling: Swift.Hashable {}
#endif
