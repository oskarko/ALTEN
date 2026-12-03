import SearchData
import SearchDomain

actor SongRemoteDataSourceSpy: SongRemoteDataSource {
    struct Request: Equatable {
        let term: String
        let page: Int
    }

    private var queuedResults: [Result<SongPage, any Error>]
    private(set) var requests: [Request] = []

    var requestedTerms: [String] { requests.map(\.term) }

    /// Each call consumes the next result; the last one is repeated once the queue is exhausted.
    init(results: [Result<SongPage, any Error>]) {
        precondition(!results.isEmpty, "Provide at least one result")
        queuedResults = results
    }

    func searchSongs(term: String, page: Int) async throws -> SongPage {
        requests.append(Request(term: term, page: page))
        let result = queuedResults.count > 1 ? queuedResults.removeFirst() : queuedResults[0]
        return try result.get()
    }
}
