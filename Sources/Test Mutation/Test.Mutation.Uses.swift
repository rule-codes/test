#if Mutation
    internal import SwiftParser
    internal import SwiftSyntax
    public import Test

    extension Test.Mutation {
        public struct Uses: Sendable, Hashable {
            var aside: Swift.Set<Swift.String> = []
            var others: Swift.Set<Swift.String> = []
            var hashers: Swift.Set<Swift.String> = []
            var shared: Swift.Set<Swift.String> = []
            var callers: [Swift.String: Swift.Set<Caller>] = [:]
            var edge = Test.Mutation.Edge()
            var errors = Test.Mutation.Errors()
        }
    }

    extension Test.Mutation.Uses {
        public init(_ texts: some Swift.Sequence<Swift.String>) {
            let trees = texts.map { Syntax(Parser.parse(source: $0)) }
            self.init(trees, errors: .init(in: trees))
        }

        init(_ trees: [Syntax], errors: Test.Mutation.Errors) {
            self.init()
            self.errors = errors
            for tree in trees {
                let own = Self(in: tree, errors: errors)
                aside.formUnion(own.aside)
                others.formUnion(own.others)
                hashers.formUnion(own.hashers)
                shared.formUnion(own.shared)
                callers.merge(own.callers) { $0.union($1) }
                edge.merge(own.edge)
            }
        }

        init(in node: Syntax, errors: Test.Mutation.Errors = .init()) {
            let visitor = Visitor(asides: Names.asides(in: node), errors: errors)
            visitor.walk(node)
            self = visitor.uses
        }

        func isHashing(_ name: Swift.String) -> Swift.Bool {
            var waiting = [name]
            var seen: Swift.Set<Swift.String> = []
            var isHashed = false
            while let next = waiting.popLast() {
                guard seen.insert(next).inserted else { continue }
                guard hashers.contains(next), !shared.contains(next) else { return false }
                for caller in callers[next] ?? [] {
                    switch caller {
                    case .hash: isHashed = true
                    case .function(let name): waiting.append(name)
                    case .other: return false
                    }
                }
            }
            return isHashed
        }

        func isAside(_ name: Swift.String) -> Swift.Bool { aside.contains(name) && !others.contains(name) }
    }
#endif
