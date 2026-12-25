#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import Test
    import Testing

    extension Allocations {
        @Test
        func `Attachment.init(name:string:) copies the string into the bytes it keeps`() {
            Self.record("Test.Attachment.init(name:string:)", expected: 1) {
                Benchmark.consume(Test.Attachment(name: "a", string: "a"))
            }
        }

        @Test
        func `Text.init(_: String) builds the segment array it keeps`() {
            Self.record("Test.Text.init(_: String)", expected: 1) {
                Benchmark.consume(Test.Text("a"))
            }
        }

        @Test
        func `Text.init(stringLiteral:) builds the segment array it keeps`() {
            Self.record("Test.Text.init(stringLiteral:)", expected: 1) {
                Benchmark.consume(Test.Text(stringLiteral: "a"))
            }
        }
        @Test
        func `A collector keeps each attachment in its list`() {
            let collector = Test.Attachment.Collector()
            let attachment = Test.Attachment(name: "a", string: "a")
            for _ in 0..<9 { collector.record(attachment) }
            // CEILING: the list the collector holds grows by doubling, so one record in many makes a buffer.
            Self.record("Test.Attachment.Collector.record(_:)", expected: 0) {
                Benchmark.consume(collector.record(attachment))
            }
        }

        @Test
        func `The description of an event identifier is one string`() {
            let identifier = Test.Event.Identifier(high: 1, low: 1)
            Self.record("Test.Event.Identifier.description", expected: 1) {
                Benchmark.consume(identifier.description)
            }
        }

        @Test
        func `A captured value keeps its description and type name`() {
            // CEILING: the standard library's reflection that writes a value and names its type.
            Self.record("Test.Expression.Value.init(capturing:label:)", expected: 5) {
                Benchmark.consume(Test.Expression.Value(capturing: 1) as Test::Test.Expression.Value)
            }
        }

        @Test
        func `Comparing answers that match their recordings makes no allocation`() {
            let texts = ["a": "a"]
            let recordings = Test.Snapshot.Recordings(texts)
            Self.record("Test.Snapshot.Recordings.compare(_:recording:)", expected: 0) {
                Benchmark.consume(recordings.compare(texts, recording: .never))
            }
        }

        @Test
        func `Facets keep the list they are given`() {
            let facets: [(name: Swift.String, result: Test::Test.Snapshot.Result)] = [(name: "a", result: .matched)]
            Self.record("Test.Snapshot.Result.Facets.init(primary:facets:)", expected: 0) {
                Benchmark.consume(Test.Snapshot.Result.Facets(primary: .matched, facets: facets))
            }
        }

        @Test
        func `Joining two texts builds the segment array the result keeps`() {
            let text = Test.Text("a")
            Self.record("Test.Text.+(_:_:)", expected: 1) { Benchmark.consume(text + text) }
        }

        @Test
        func `Appending a text builds the segment array the result keeps`() {
            let text = Test.Text("a")
            var joined = text
            Self.record("Test.Text.+=(_:_:)", expected: 1) {
                joined += text
                Benchmark.consume(joined)
            }
        }

        @Test
        func `A measurement keeps its durations sorted`() {
            let durations: [Swift.Duration] = [.zero]
            // CEILING: the sorted copy the measurement keeps is a buffer and the object that owns it.
            Self.record("Test.Benchmark.Measurement.init(durations:)", expected: 2) {
                Benchmark.consume(Test.Benchmark.Measurement(durations: durations))
            }
        }

        @Test
        func `The description of a benchmark failure is one string that grows once`() {
            let error = Test.Benchmark.Error.thresholdExceeded(
                test: "a",
                metric: .min,
                expected: .zero,
                actual: .zero
            )
            // CEILING: interpolation reserves for the literal text, so the values appended to it grow the string once.
            Self.record("Test.Benchmark.Error.description", expected: 2) {
                Benchmark.consume(error.description)
            }
        }
    }
#endif
