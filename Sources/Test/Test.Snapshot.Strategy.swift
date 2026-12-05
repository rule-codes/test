public import Async_Callback
public import Byte
public import Witness

extension Test.Snapshot {

    public struct Strategy<Value, Format>: Witness.`Protocol` where Format: Sendable {

        public var pathExtension: String?

        public var diffing: Diffing<Format>

        public var snapshot: (Value) -> Async.Callback<Format>

        public var synchronous: ((Value) -> Format)?

        public init(
            pathExtension: String?,
            diffing: Diffing<Format>,
            asyncSnapshot: @escaping (_ value: Value) -> Async.Callback<Format>
        ) {
            self.pathExtension = pathExtension
            self.diffing = diffing
            self.snapshot = asyncSnapshot
            self.synchronous = nil
        }

        public init(
            pathExtension: String?,
            diffing: Diffing<Format>,
            snapshot: @escaping (_ value: Value) -> Format
        ) {
            self.pathExtension = pathExtension
            self.diffing = diffing
            self.synchronous = snapshot
            self.snapshot = { value in Async.Callback(value: snapshot(value)) }
        }

        init(
            pathExtension: String?,
            diffing: Diffing<Format>,
            synchronous: ((Value) -> Format)?,
            asyncSnapshot: @escaping (Value) -> Async.Callback<Format>
        ) {
            self.pathExtension = pathExtension
            self.diffing = diffing
            self.synchronous = synchronous
            self.snapshot = asyncSnapshot
        }
    }
}

extension Test.Snapshot.Strategy {
    public func pullback<NewValue>(
        _ transform: @escaping (_ otherValue: NewValue) -> Value
    ) -> Test.Snapshot.Strategy<NewValue, Format> {
        let capturedSnapshot = self.snapshot
        let capturedSyncSnapshot = self.synchronous

        var newSyncSnapshot: ((NewValue) -> Format)?
        if let sync = capturedSyncSnapshot {
            newSyncSnapshot = { newValue in sync(transform(newValue)) }
        }

        return Test.Snapshot.Strategy<NewValue, Format>(
            pathExtension: pathExtension,
            diffing: diffing,
            synchronous: newSyncSnapshot,
            asyncSnapshot: { newValue in
                capturedSnapshot(transform(newValue))
            }
        )
    }

    public func pullback<NewValue>(
        asynchronous transform: @escaping (_ otherValue: NewValue) -> Async.Callback<Value>
    ) -> Test.Snapshot.Strategy<NewValue, Format> {
        let capturedSnapshot = self.snapshot
        return Test.Snapshot.Strategy<NewValue, Format>(
            pathExtension: pathExtension,
            diffing: diffing,
            asyncSnapshot: { newValue in
                Async.Callback {
                    await capturedSnapshot(await transform(newValue)())()
                }
            }
        )
    }

    public func capture(_ value: Value) async -> Format {
        await snapshot(value)()
    }

    public var isSynchronous: Bool {
        synchronous != nil
    }

    @available(*, deprecated, renamed: "synchronous")
    public var syncSnapshot: ((Value) -> Format)? {
        get { synchronous }
        set { synchronous = newValue }
    }

    @available(*, deprecated, renamed: "pullback(asynchronous:)")
    public func asyncPullback<NewValue>(
        _ transform: @escaping (_ otherValue: NewValue) -> Async.Callback<Value>
    ) -> Test.Snapshot.Strategy<NewValue, Format> {
        pullback(asynchronous: transform)
    }
}

extension Test.Snapshot {

    public typealias SimplyStrategy<Format> = Strategy<Format, Format>
}

extension Test.Snapshot.Strategy where Value == Format {

    public init(pathExtension: String?, diffing: Test.Snapshot.Diffing<Format>) {
        self.init(
            pathExtension: pathExtension,
            diffing: diffing,
            snapshot: { $0 }
        )
    }
}

extension Test.Snapshot.Strategy {

    public func redacting(
        _ redactions: [Test.Snapshot.Redaction<Format>]
    ) -> Self {
        guard !redactions.isEmpty else { return self }

        let redact: (Format) -> Format = { format in
            redactions.reduce(format) { result, redaction in
                redaction.apply(result)
            }
        }

        let capturedSnapshot = self.snapshot

        return Self(
            pathExtension: pathExtension,
            diffing: diffing,
            synchronous: synchronous.map { sync in
                { value in redact(sync(value)) }
            },
            asyncSnapshot: { value in
                Async.Callback {
                    redact(await capturedSnapshot(value)())
                }
            }
        )
    }

    public func redacting(
        _ redaction: Test.Snapshot.Redaction<Format>
    ) -> Self {
        redacting([redaction])
    }
}

extension Test.Snapshot.Strategy where Value == [Byte], Format == [Byte] {

    public static var data: Self {
        Test.Snapshot.Strategy(pathExtension: "bin", diffing: .data)
    }
}

extension Test.Snapshot.Strategy where Value == String, Format == String {

    public static var text: Self {
        Test.Snapshot.Strategy(pathExtension: "txt", diffing: .text)
    }

    public static var lines: Self {
        Test.Snapshot.Strategy(pathExtension: "txt", diffing: .lines)
    }
}

extension Test.Snapshot.Strategy where Format == String {

    #if !hasFeature(Embedded)
        public static func description<V>() -> Test.Snapshot.Strategy<V, String> {
            Test.Snapshot.Strategy<String, String>.lines.pullback { String(describing: $0) }
        }
    #endif

    public static func description<V: CustomStringConvertible>()
        -> Test.Snapshot.Strategy<V, String>
    {
        Test.Snapshot.Strategy<String, String>.lines.pullback { $0.description }
    }

    @available(*, deprecated, renamed: "description()")
    public static func customDescription<V: CustomStringConvertible>()
        -> Test.Snapshot.Strategy<V, String>
    {
        description()
    }

    public static func debugDescription<V: CustomDebugStringConvertible>()
        -> Test.Snapshot.Strategy<V, String>
    {
        Test.Snapshot.Strategy<String, String>.lines.pullback { $0.debugDescription }
    }
}

#if !hasFeature(Embedded)
    extension Test.Snapshot.Strategy where Format == String {

        public static var dump: Self {
            Test.Snapshot.Strategy(
                pathExtension: "txt",
                diffing: .lines,
                snapshot: { value in
                    var output = ""
                    Swift::dump(value, to: &output)
                    return output
                }
            )
        }
    }
#endif
