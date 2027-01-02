#if Coverage || Mutation
    internal import SwiftParser
    internal import SwiftSyntax
    public import Test
    internal import Text

    extension Test.Coverage {
        public struct Uncounted: Sendable {
            let loops: [Loop]

            public init(source: Swift.String) {
                let tree = Parser.parse(source: source)
                let visitor = Visitor(converter: SourceLocationConverter(fileName: "", tree: tree))
                visitor.walk(tree)
                loops = visitor.loops
            }
        }
    }

    extension Test.Coverage.Uncounted {
        typealias Loop = (start: Text::Text.Location, body: Span, counted: [Span])

        func loop(of position: Text::Text.Location) -> Loop? {
            guard let innermost = loops.lazy.filter({ $0.body.contains(position) }).max(by: { $0.start < $1.start }) else { return nil }
            return innermost.counted.contains { $0.contains(position) } ? nil : innermost
        }

        func counted(_ regions: [Test.Coverage.Region]) -> [Test.Coverage.Region] {
            let starts = Swift.Set(regions.map(\.start))
            func count(at position: Text::Text.Location, _ read: Swift.Int) -> Swift.Int {
                guard read == 0, let loop = loop(of: position), starts.contains(loop.body.start) else { return read }
                return count(at: loop.start, Test.Coverage.Region.innermost(at: loop.start, in: regions)?.count ?? 0)
            }
            return regions.map { .init(file: $0.file, start: $0.start, end: $0.end, count: count(at: $0.start, $0.count)) }
        }
    }

    extension Test.Coverage.Uncounted {
        private final class Visitor: SyntaxVisitor {
            let converter: SourceLocationConverter
            var loops: [Loop] = []

            init(converter: SourceLocationConverter) {
                self.converter = converter
                super.init(viewMode: .sourceAccurate)
            }

            override func visit(_ node: ForStmtSyntax) -> SyntaxVisitorContinueKind {
                guard node.sequence.is(PackExpansionExprSyntax.self) else { return .visitChildren }
                let counters = Counters(viewMode: .sourceAccurate)
                counters.walk(node.body)
                loops.append(
                    (
                        position(node.forKeyword.positionAfterSkippingLeadingTrivia),
                        span(node.body.positionAfterSkippingLeadingTrivia, node.body.endPositionBeforeTrailingTrivia),
                        counters.spans.map { span($0.start, $0.end) }
                    )
                )
                return .visitChildren
            }

            private func span(_ start: AbsolutePosition, _ end: AbsolutePosition) -> Span { .init(start: position(start), end: position(end)) }

            private func position(_ position: AbsolutePosition) -> Text::Text.Location {
                let place = converter.location(for: position)
                return .init(counting: place.line, place.column)
            }
        }

        private final class Counters: SyntaxVisitor {
            var spans: [(start: AbsolutePosition, end: AbsolutePosition)] = []

            private func counted(_ node: some SyntaxProtocol) -> SyntaxVisitorContinueKind {
                spans.append((node.positionAfterSkippingLeadingTrivia, node.endPositionBeforeTrailingTrivia))
                return .skipChildren
            }

            override func visit(_ node: CodeBlockSyntax) -> SyntaxVisitorContinueKind {
                if let branch = node.parent?.as(IfExprSyntax.self) { return branch.body == node ? counted(node) : .visitChildren }
                if let loop = node.parent?.as(ForStmtSyntax.self) { return loop.sequence.is(PackExpansionExprSyntax.self) ? .visitChildren : counted(node) }
                let own = [SyntaxKind.guardStmt, .whileStmt, .repeatStmt, .catchClause].contains { $0 == node.parent?.kind }
                return own ? counted(node) : .visitChildren
            }

            override func visit(_ node: SwitchCaseSyntax) -> SyntaxVisitorContinueKind { counted(node) }

            override func visit(_ node: UnresolvedTernaryExprSyntax) -> SyntaxVisitorContinueKind {
                _ = counted(node.thenExpression)
                return .visitChildren
            }

            override func visit(_ node: CodeBlockItemListSyntax) -> SyntaxVisitorContinueKind {
                let first = node.first { $0.item.as(ExpressionStmtSyntax.self)?.expression.is(SwitchExprSyntax.self) == true }
                if let first { spans.append((first.endPositionBeforeTrailingTrivia, node.endPosition)) }
                return .visitChildren
            }
        }
    }
#endif
