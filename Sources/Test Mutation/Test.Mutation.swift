#if Mutation
    internal import ECMA_48
    public import Path
    public import Source
    public import Source_Identity
    public import Test
    public import Test_Coverage
    public import Text

    extension Test {
        public struct Mutation: Sendable, Hashable {
            public let kind: Kind
            public let file: Path::Path
            public let position: Text::Text.Location
            public let last: Text::Text.Line.Number
            let declared: Swift.ClosedRange<Text::Text.Line.Number>?
            public let change: Swift.String
            public let isPublic: Swift.Bool
            public let identity: Source::Source.Identity
            let span: Swift.Range<Swift.Int>
            let pieces: [Piece]
        }
    }

    extension Test.Mutation {
        public func isOn(_ changes: Changes) -> Swift.Bool { changes.holds(file, position.line, through: last) }

        public static func chosen(_ mutations: [Self], in regions: [Test.Coverage.Region]) -> [Self] {
            let own = Dictionary(grouping: regions, by: \.file)
            let ran = mutations.filter { Test.Coverage.Region.ran($0.position, in: own[$0.file] ?? []) }
            var chosen: [Self] = []
            for candidate in ran.sorted(by: { ($0.file.string, $0.position.line, $0.kind, $0.position) < ($1.file.string, $1.position.line, $1.kind, $1.position) }) {
                if let last = chosen.last, last.file == candidate.file, last.position.line == candidate.position.line { continue }
                chosen.append(candidate)
            }
            return chosen
        }

        public typealias Refused = (named: Swift.Set<Swift.Int>, beside: Swift.Set<Swift.Int>)

        public static func refused(_ output: Swift.String, root: Swift.String, mutations: [Swift.Int: Self]) -> Refused {
            var refused: Refused = ([], [])
            let files = mutations.reduce(into: [Swift.String: [Swift.Int: Self]]()) { files, mutation in
                files[mutation.value.file.description, default: [:]][mutation.key] = mutation.value
            }
            for line in ECMA.`48`.Control.stripping(output).split(separator: "\n") {
                guard let error = line.firstRange(of: ": error: ") else { continue }
                let before = line[..<error.lowerBound]
                guard let start = before.firstRange(of: root + "/") else { continue }
                let place = before[start.upperBound...].split(separator: ":")
                guard place.count >= 2, let number = Swift.UInt(place[1]).map(Text::Text.Line.Number.init(_:)) else { continue }
                let own = files[Swift.String(place[0]), default: [:]]
                let earlier = own.filter { $0.value.position.line <= number }
                let holding = earlier.filter { number <= $0.value.last }
                let around = own.filter { $0.value.declared?.contains(number) == true }
                let isLong = line[error.upperBound...].contains("unable to type-check this expression in reasonable time")
                if !around.isEmpty, isLong || holding.isEmpty && !around.contains(where: { $0.value.position.line <= number }) {
                    refused.beside.formUnion(around.keys)
                    continue
                }
                guard let nearest = (holding.isEmpty ? earlier : holding).max(by: { $0.value.position < $1.value.position }) else { continue }
                refused.named.insert(nearest.key)
            }
            refused.beside.subtract(refused.named)
            return refused
        }
    }
#endif
