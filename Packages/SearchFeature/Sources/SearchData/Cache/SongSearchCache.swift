public import SearchDomain

/// Identifies a page of results for a search.
public struct SongSearchCacheKey: Hashable, Sendable {
    public let term: String
    public let page: Int

    public init(query: SearchQuery, page: Int) {
        // The API is case insensitive, so "Queen" and "queen" share the same entry.
        term = query.term.lowercased()
        self.page = page
    }
}

/// Storage for pages of search results.
/// Abstracted so a persistent implementation can replace the in-memory one.
public protocol SongSearchCache: Sendable {
    func page(forKey key: SongSearchCacheKey) async -> SongPage?
    func setPage(_ page: SongPage, forKey key: SongSearchCacheKey) async
}

extension InMemoryExpiringCache: SongSearchCache where Key == SongSearchCacheKey, Value == SongPage {
    public func page(forKey key: SongSearchCacheKey) async -> SongPage? {
        value(forKey: key)
    }

    public func setPage(_ page: SongPage, forKey key: SongSearchCacheKey) async {
        setValue(page, forKey: key)
    }
}
