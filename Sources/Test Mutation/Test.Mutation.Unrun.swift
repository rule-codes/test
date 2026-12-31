#if Mutation
    internal import Path
    public import Source
    public import Source_Identity
    internal import SwiftParser
    internal import SwiftSyntax
    public import Test
    public import Test_Coverage

    extension Test.Mutation {
        public struct Unrun: Sendable, Hashable {
            public let region: Test.Coverage.Region
            public let text: Swift.String
            public let identity: Source::Source.Identity
        }
    }

    extension Test.Mutation.Unrun {
        public static func outermost(_ regions: [Test.Coverage.Region], in sources: [Swift.String: Swift.String]) -> [Self] {
            let shown = Test.Coverage.Region.outermost(regions)
            let trees = Swift.Dictionary(grouping: shown, by: \.file.description).keys.reduce(into: [:]) { trees, file in
                trees[file] = sources[file].map { Parser.parse(source: $0) }
            }
            return shown.compactMap { region in
                let file = region.file.description
                guard let source = sources[file], let tree = trees[file] else { return nil }
                return .init(region: region, text: region.text(in: source), identity: identity(of: region, in: tree))
            }
        }

        private static func identity(of region: Test.Coverage.Region, in tree: SourceFileSyntax) -> Source::Source.Identity {
            let converter = SourceLocationConverter(fileName: region.file.description, tree: tree)
            let start = converter.position(ofLine: region.start.line, column: region.start.column)
            let end = converter.position(ofLine: region.end.line, column: region.end.column)
            let declaration = tree.token(at: start).flatMap { Test.Mutation.Declaration(holding: $0) }
            let tokens = (declaration?.node ?? Syntax(tree)).tokens(viewMode: .sourceAccurate)
            let before = tokens.count { $0.positionAfterSkippingLeadingTrivia < start }
            let within = tokens.count { $0.positionAfterSkippingLeadingTrivia >= start && $0.positionAfterSkippingLeadingTrivia < end }
            return .init(
                [region.file.description, declaration?.title ?? "", "unrun"],
                code: [region.file.description, declaration?.title ?? "", tokens.map(\.text).joined(separator: " "), "\(before)", "\(within)"]
            )
        }
    }
#endif
