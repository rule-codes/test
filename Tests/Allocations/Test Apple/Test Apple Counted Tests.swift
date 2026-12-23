#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import Path
    import Test
    import Test_Apple
    import Testing

    extension Allocations {
        @Test
        func `A recorder shares the text of the path it is given`() {
            let path: Path = "/a"
            Self.record("Test.Apple.Recorder.init(fileID:filePath:line:column:)", expected: 0) {
                Benchmark.consume(Test::Test.Apple.Recorder(fileID: "a", filePath: path, line: 1, column: 1))
            }
        }
    }
#endif
