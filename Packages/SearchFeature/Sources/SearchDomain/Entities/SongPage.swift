/// One page of search results.
public struct SongPage: Hashable, Sendable {
    public let songs: [Song]
    /// Whether the service can return more results after this page.
    public let hasMore: Bool

    public init(songs: [Song], hasMore: Bool) {
        self.songs = songs
        self.hasMore = hasMore
    }

    public static let empty = SongPage(songs: [], hasMore: false)
}
