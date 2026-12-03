public import SearchDomain

/// Storage for search results by normalized search term.
/// Abstracted so a persistent implementation can replace the in-memory one.
public protocol SongSearchCache: Sendable {
    func songs(forKey key: String) async -> [Song]?
    func setSongs(_ songs: [Song], forKey key: String) async
}

extension InMemoryExpiringCache: SongSearchCache where Key == String, Value == [Song] {
    public func songs(forKey key: String) async -> [Song]? {
        value(forKey: key)
    }

    public func setSongs(_ songs: [Song], forKey key: String) async {
        setValue(songs, forKey: key)
    }
}
