public protocol SearchSongsUseCase: Sendable {
    func execute(term: String) async throws -> [Song]
}

public struct DefaultSearchSongsUseCase: SearchSongsUseCase {
    private let repository: any SongRepository

    public init(repository: any SongRepository) {
        self.repository = repository
    }

    public func execute(term: String) async throws -> [Song] {
        guard let query = SearchQuery(term) else { return [] }
        return try await repository.searchSongs(matching: query)
    }
}
