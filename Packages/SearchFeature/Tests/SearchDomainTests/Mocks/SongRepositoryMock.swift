import SearchDomain

actor SongRepositoryMock: SongRepository {
    struct Request: Equatable {
        let term: String
        let page: Int
    }

    private let result: Result<SongPage, any Error>
    private(set) var receivedRequests: [Request] = []

    init(result: Result<SongPage, any Error> = .success(.empty)) {
        self.result = result
    }

    func searchSongs(matching query: SearchQuery, page: Int) async throws -> SongPage {
        receivedRequests.append(Request(term: query.term, page: page))
        return try result.get()
    }
}

extension Song {
    static func stub(id: Int = 1, title: String = "Song", artistName: String = "Artist") -> Song {
        Song(id: id, title: title, artistName: artistName)
    }
}
