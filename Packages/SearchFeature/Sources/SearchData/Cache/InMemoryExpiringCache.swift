/// Thread-safe in-memory cache whose entries expire after a fixed time to live.
///
/// Expiration is measured with `ContinuousClock`, which is monotonic, so changing
/// the device date does not make entries live longer or expire early.
public actor InMemoryExpiringCache<Key: Hashable & Sendable, Value: Sendable> {
    private struct Entry {
        let value: Value
        let expirationInstant: ContinuousClock.Instant
    }

    private let timeToLive: Duration
    private let now: @Sendable () -> ContinuousClock.Instant
    private var entries: [Key: Entry] = [:]

    public init(
        timeToLive: Duration,
        now: @escaping @Sendable () -> ContinuousClock.Instant = { .now }
    ) {
        precondition(timeToLive > .zero, "The time to live must be positive")
        self.timeToLive = timeToLive
        self.now = now
    }

    /// Returns the stored value, or `nil` if there is none or it has expired.
    public func value(forKey key: Key) -> Value? {
        guard let entry = entries[key] else { return nil }
        guard now() < entry.expirationInstant else {
            entries[key] = nil
            return nil
        }
        return entry.value
    }

    /// Stores the value, replacing any previous one and restarting its time to live.
    public func setValue(_ value: Value, forKey key: Key) {
        removeExpiredEntries()
        entries[key] = Entry(value: value, expirationInstant: now().advanced(by: timeToLive))
    }

    public func removeAllValues() {
        entries.removeAll()
    }

    var entryCount: Int {
        entries.count
    }

    private func removeExpiredEntries() {
        let currentInstant = now()
        entries = entries.filter { $0.value.expirationInstant > currentInstant }
    }
}
