import Synchronization

extension Test.Attachment {

    public final class Collector: Sendable {
        // SAFETY: synchronous test code records attachments from any thread, so an actor cannot hold them; a Mutex owns the list.
        private let _storage = Mutex<[Test.Attachment]>([])

        private let _observer: (@Sendable (Test.Attachment) -> Void)?

        public init(observer: (@Sendable (Test.Attachment) -> Void)? = nil) {
            self._observer = observer
        }
    }

    public static let collector = Collector()
}

extension Test.Attachment.Collector {

    public func record(_ attachment: Test.Attachment) {
        _storage.withLock { $0.append(attachment) }
        _observer?(attachment)
    }

    public func drain() -> [Test.Attachment] {
        _storage.withLock {
            let result = $0
            $0 = []
            return result
        }
    }

    public var isEmpty: Bool {
        _storage.withLock { $0.isEmpty }
    }
}
