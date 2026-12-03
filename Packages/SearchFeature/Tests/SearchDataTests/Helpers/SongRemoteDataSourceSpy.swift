import SearchData
import SearchDomain

actor SongRemoteDataSourceSpy: SongRemoteDataSource {
    private var queuedResults: [Result<[Song], any Error>]
    private(set) var requestedTerms: [String] = []

    /// Each call consumes the next result; the last one is repeated once the queue is exhausted.
    init(results: [Result<[Song], any Error>]) {
        precondition(!results.isEmpty, "Provide at least one result")
        queuedResults = results
    }

    func searchSongs(term: String) async throws -> [Song] {
        requestedTerms.append(term)
        let result = queuedResults.count > 1 ? queuedResults.removeFirst() : queuedResults[0]
        return try result.get()
    }
}
