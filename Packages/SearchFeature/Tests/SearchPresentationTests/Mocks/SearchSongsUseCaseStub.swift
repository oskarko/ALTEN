import SearchDomain

/// Test double that can hold a request in flight until the test decides to release it,
/// which makes the ordering of concurrent requests deterministic.
actor SearchSongsUseCaseStub: SearchSongsUseCase {
    struct Request: Hashable {
        let term: String
        let page: Int
    }

    private var results: [Request: Result<SongPage, any Error>] = [:]
    private var heldRequests: Set<Request> = []
    private var pendingReleases: [Request: CheckedContinuation<Void, Never>] = [:]
    private let startedContinuation: AsyncStream<Request>.Continuation

    private(set) var executedRequests: [Request] = []

    var executedTerms: [String] { executedRequests.map(\.term) }

    /// Emits each request as soon as it has started (and, if held, is suspended).
    nonisolated let startedRequests: AsyncStream<Request>

    init() {
        (startedRequests, startedContinuation) = AsyncStream.makeStream()
    }

    func setResult(_ result: Result<SongPage, any Error>, for term: String, page: Int = 0) {
        results[Request(term: term, page: page)] = result
    }

    /// The next request for `term` and `page` will not finish until `release(_:page:)` is called.
    /// It deliberately ignores cancellation, like a response that arrives late.
    func hold(_ term: String, page: Int = 0) {
        heldRequests.insert(Request(term: term, page: page))
    }

    func release(_ term: String, page: Int = 0) {
        pendingReleases.removeValue(forKey: Request(term: term, page: page))?.resume()
    }

    func execute(term: String, page: Int) async throws -> SongPage {
        let request = Request(term: term, page: page)
        executedRequests.append(request)

        if heldRequests.contains(request) {
            await withCheckedContinuation { continuation in
                pendingReleases[request] = continuation
                startedContinuation.yield(request)
            }
        } else {
            startedContinuation.yield(request)
        }

        return try results[request, default: .success(.empty)].get()
    }
}

extension Song {
    static func stub(id: Int, title: String = "Song") -> Song {
        Song(id: id, title: title, artistName: "Artist")
    }
}

extension SongPage {
    static func stub(ids: ClosedRange<Int>, hasMore: Bool = false) -> SongPage {
        SongPage(songs: ids.map { Song.stub(id: $0) }, hasMore: hasMore)
    }
}
