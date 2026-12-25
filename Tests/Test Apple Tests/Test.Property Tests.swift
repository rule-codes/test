#if Property
    import Arbitrary
    import Synchronization
    internal import Test
    import Testing

    import Test_Apple

    private func recorded(_ body: @escaping @Sendable () async -> Void) async throws -> [Swift.String] {
        // SAFETY: an issue is recorded from whichever task runs it, so no actor can hold the list; a Mutex owns it.
        let issues = Mutex<[Swift.String]>([])
        let capture = Testing.IssueHandlingTrait.compactMapIssues { issue in
            issues.withLock { $0.append(issue.comments.map(\.rawValue).joined(separator: "\n")) }
            return nil
        }
        try await capture.provideScope(for: try #require(Testing.Test.current), testCase: Testing.Test.Case.current) {
            await body()
        }
        return issues.withLock { $0 }
    }

    extension Test::Test.Property {
        @Suite struct `Apple Property Tests` {
            @Suite struct Unit {}
        }
    }

    extension Test::Test.Property.`Apple Property Tests`.Unit {
        @Test(.timeLimit(.minutes(1)))
        func `expectations that fail on many values are one issue with the seed and the smallest value`() async throws {
            let issues = try await recorded {
                await Test::Test.Property(seed: 7).expect(.integer(in: 0...1_000)) { value in
                    #expect(value < 100)
                }
            }
            #expect(issues.count == 1)
            let issue = try #require(issues.first)
            #expect(issue.contains("replay with Test.Property(seed: 7)"))
            #expect(issue.contains("\nsmallest: 100\n"))
        }

        @Test(.timeLimit(.minutes(1)))
        func `a body that throws is one issue`() async throws {
            struct TooLarge: Swift.Error {}
            let issues = try await recorded {
                await Test::Test.Property(seed: 7).expect(.integer(in: 0...1_000)) { value in
                    if value >= 100 { throw TooLarge() }
                }
            }
            #expect(issues.count == 1)
            #expect(issues.first?.contains("\nsmallest: 100\nreason: TooLarge()") == true)
        }

        @Test(.timeLimit(.minutes(1)))
        func `a body that holds records nothing`() async throws {
            let issues = try await recorded {
                await Test::Test.Property(seed: 7).expect(.integer(in: 0...99)) { value in
                    #expect(value < 100)
                }
            }
            #expect(issues.isEmpty)
        }
    }
#endif
