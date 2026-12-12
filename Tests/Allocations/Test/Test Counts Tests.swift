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
        func `Text.init(_:) builds the segment array it keeps`() {
            Self.record("Test.Text.init(_:)", expected: 1) {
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
        func `Strategy.dump keeps its snapshot closures`() {
            Self.record("Test.Snapshot.Strategy.dump", expected: 2) {
                Benchmark.consume(Test.Snapshot.Strategy<Int, String>.dump)
            }
        }
    }
#endif
