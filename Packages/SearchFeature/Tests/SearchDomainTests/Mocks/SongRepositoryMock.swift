import SearchDomain

actor SongRepositoryMock: SongRepository {
    private let result: Result<[Song], any Error>
    private(set) var receivedQueries: [SearchQuery] = []

    init(result: Result<[Song], any Error> = .success([])) {
        self.result = result
    }

    func searchSongs(matching query: SearchQuery) async throws -> [Song] {
        receivedQueries.append(query)
        return try result.get()
    }
}

extension Song {
    static func stub(id: Int = 1, title: String = "Song", artistName: String = "Artist") -> Song {
        Song(id: id, title: title, artistName: artistName)
    }
}
