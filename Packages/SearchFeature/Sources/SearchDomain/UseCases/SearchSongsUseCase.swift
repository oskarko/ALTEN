public protocol SearchSongsUseCase: Sendable {
    /// Returns the zero-based `page` of songs matching `term`.
    func execute(term: String, page: Int) async throws -> SongPage
}

public struct DefaultSearchSongsUseCase: SearchSongsUseCase {
    private let repository: any SongRepository

    public init(repository: any SongRepository) {
        self.repository = repository
    }

    public func execute(term: String, page: Int) async throws -> SongPage {
        precondition(page >= 0, "Pages are zero-based")
        guard let query = SearchQuery(term) else { return .empty }
        return try await repository.searchSongs(matching: query, page: page)
    }
}
