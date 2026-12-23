extension Test.Snapshot {
    @frozen public struct Recordings: Hashable {
        public let texts: [String: String]

        public init(_ texts: [String: String]) {
            self.texts = texts
        }
    }
}

extension Test.Snapshot.Recordings {
    public func compare(_ answers: [String: String], recording: Test.Snapshot.Recording) -> Comparison {
        var failures: [String] = []
        var kept = texts
        let changed = answers.filter { texts[$0.key] != $0.value }
        for (name, answer) in changed.sorted(by: { $0.key < $1.key }) {
            guard let text = texts[name] else {
                if recording == .never { failures.append("\(name) has no recording") } else { kept[name] = answer }
                continue
            }
            if recording == .failed || recording == .all { kept[name] = answer }
            if recording != .all { failures.append("\(name) differs from its recording\n\(Self.difference(text, answer))") }
        }
        let unanswered = texts.keys.filter { answers[$0] == nil }
        for name in unanswered.sorted() {
            if recording == .all { kept[name] = nil } else { failures.append("\(name) is recorded and nothing answers it") }
        }
        return Comparison(failures: failures, kept: .init(kept))
    }

    static func difference(_ text: String, _ answer: String) -> String {
        func lines(_ text: String) -> [String] { text.split(separator: "\n", omittingEmptySubsequences: false).map(String.init) }
        return Test.Snapshot.Diff.styled(lines(text), lines(answer)).plain
    }
}
