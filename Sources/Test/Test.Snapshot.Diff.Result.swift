public import Difference

extension Test.Snapshot.Diff {

    @frozen public struct Result: Sendable, Hashable {

        public let summary: String

        public let unified: Test.Text?

        public let structuralOperations: [Operation]?

        public init(
            summary: String,
            unified: Test.Text? = nil,
            structuralOperations: [Operation]? = nil
        ) {
            self.summary = summary
            self.unified = unified
            self.structuralOperations = structuralOperations
        }
    }
}

extension Test.Snapshot.Diff.Result {

    public typealias Operation = Difference::Difference.Change<Swift::String, Swift::String>
}

extension Test.Snapshot.Diff.Result: CustomStringConvertible {

    public var description: String {
        if let diff = unified {
            return "\(summary)\n\(diff.plain)"
        }
        return summary
    }
}

#if !hasFeature(Embedded)
    extension Test.Snapshot.Diff.Result: Codable {

        private enum CodingKeys: Swift::String, CodingKey {
            case summary
            case unified = "unifiedDiff"
            case structuralOperations
        }
    }
#endif
