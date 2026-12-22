extension Test.Snapshot.Recordings {
    @frozen public struct Comparison: Hashable {
        public let failures: [String]

        public let kept: Test.Snapshot.Recordings

        public init(failures: [String], kept: Test.Snapshot.Recordings) {
            self.failures = failures
            self.kept = kept
        }
    }
}
