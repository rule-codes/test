#if Property
    public import Arbitrary
    internal import Synchronization
    public import Test
    public import Testing

    extension Test::Test.Property {
        private static func report(_ text: Swift.String, at sourceLocation: Testing.SourceLocation) {
            Testing.Issue.record(Testing.Comment(rawValue: text), sourceLocation: sourceLocation)
        }

        public func expect<Value: Sendable, Reason: Swift.Error>(
            _ arbitrary: Arbitrary<Value>,
            sourceLocation: Testing.SourceLocation = #_sourceLocation,
            _ body: @Sendable (Value) async throws(Reason) -> Void
        ) async {
            guard let test = Testing.Test.current else {
                Self.report("a property is expected inside a test", at: sourceLocation)
                return
            }
            let testCase = Testing.Test.Case.current
            do throws(Failure<Value, Expectations>) {
                try await check(arbitrary) { value async throws(Expectations) in
                    // SAFETY: an expectation is recorded from whichever task runs it, so no actor can hold the list; a Mutex owns it.
                    let recorded = Mutex<[Swift.String]>([])
                    let capture = Testing.IssueHandlingTrait.compactMapIssues { issue in
                        guard issue.isFailure else { return issue }
                        recorded.withLock { $0.append(Swift.String(describing: issue)) }
                        return nil
                    }
                    do throws(any Swift.Error) {
                        try await capture.provideScope(for: test, testCase: testCase) { try await body(value) }
                    } catch {
                        recorded.withLock { $0.append(Swift.String(describing: error)) }
                    }
                    let issues = recorded.withLock { $0 }
                    guard issues.isEmpty else { throw Expectations(issues: issues) }
                }
            } catch {
                Self.report(error.description, at: sourceLocation)
            }
        }
    }
#endif
