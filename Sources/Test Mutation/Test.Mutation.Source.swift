#if Mutation
    public import Path
    internal import SwiftOperators
    internal import SwiftParser
    internal import SwiftSyntax
    public import Test

    extension Test.Mutation {
        public struct Source: Sendable {
            public let mutations: [Test.Mutation]
            let bytes: [Swift.UInt8]

            public init(_ text: Swift.String, file: Path::Path, uses: Test.Mutation.Uses? = nil, platform: Test.Mutation.Platform = .host, leaving: Swift.Set<Swift.String> = []) {
                bytes = Swift.Array(text.utf8)
                let tree = OperatorTable.standardOperators.foldAll(Parser.parse(source: text)) { _ in }
                let converter = SourceLocationConverter(fileName: file.string, tree: tree)
                let own = uses.map { Test.Mutation.Uses([Syntax(tree)], errors: $0.errors) } ?? Test.Mutation.Uses([text])
                let visitor = Visitor(file: file, converter: converter, uses: uses ?? own, own: own, platform: platform, leaving: leaving)
                visitor.walk(tree)
                mutations = visitor.mutations
            }
        }
    }

    extension Test.Mutation.Source {
        public func written(_ mutations: [Swift.Int: Test.Mutation]) -> Swift.String {
            let ordered = mutations.sorted { ($0.value.span.lowerBound, $1.value.span.upperBound, $0.key) < ($1.value.span.lowerBound, $0.value.span.upperBound, $1.key) }
            return Swift.String(decoding: rendered(0..<bytes.count, ordered[...]), as: Swift.UTF8.self)
        }

        private func rendered(_ span: Swift.Range<Swift.Int>, _ mutations: Swift.ArraySlice<(key: Swift.Int, value: Test.Mutation)>) -> [Swift.UInt8] {
            var result: [Swift.UInt8] = []
            var position = span.lowerBound
            var rest = mutations
            while let (number, change) = rest.popFirst() {
                guard change.span.lowerBound >= position, change.span.upperBound <= span.upperBound else { continue }
                result += text(position, change.span.lowerBound)
                for piece in change.pieces {
                    switch piece {
                    case .text(let text): result += text.utf8
                    case .number: result += "\(number)".utf8
                    case .source(let inner): result += rendered(inner, rest)
                    }
                }
                position = change.span.upperBound
            }
            return result + text(position, span.upperBound)
        }

        private func text(_ start: Swift.Int, _ end: Swift.Int) -> Swift.ArraySlice<Swift.UInt8> {
            bytes.prefix(Swift.max(end, 0)).dropFirst(Swift.max(start, 0))
        }
    }

    extension Test.Mutation.Source: Swift.Equatable {}
    extension Test.Mutation.Source: Swift.Hashable {}
#endif
