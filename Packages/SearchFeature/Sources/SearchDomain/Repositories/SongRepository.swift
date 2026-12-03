public protocol SongRepository: Sendable {
    /// Returns the zero-based `page` of results for `query`.
    /// Implementations must honour task cancellation by throwing `CancellationError`.
    func searchSongs(matching query: SearchQuery, page: Int) async throws -> SongPage
}
