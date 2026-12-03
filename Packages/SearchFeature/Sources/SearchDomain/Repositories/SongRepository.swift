public protocol SongRepository: Sendable {
    /// Implementations must honour task cancellation by throwing `CancellationError`.
    func searchSongs(matching query: SearchQuery) async throws -> [Song]
}
