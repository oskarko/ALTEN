import SearchDomain

/// Test double that can hold a search in flight until the test decides to release it,
/// which makes the ordering of concurrent searches deterministic.
actor SearchSongsUseCaseStub: SearchSongsUseCase {
    private var results: [String: Result<[Song], any Error>] = [:]
    private var heldTerms: Set<String> = []
    private var pendingReleases: [String: CheckedContinuation<Void, Never>] = [:]
    private let startedContinuation: AsyncStream<String>.Continuation

    private(set) var executedTerms: [String] = []

    /// Emits each term as soon as its search has started (and, if held, is suspended).
    nonisolated let startedSearches: AsyncStream<String>

    init() {
        (startedSearches, startedContinuation) = AsyncStream.makeStream()
    }

    func setResult(_ result: Result<[Song], any Error>, for term: String) {
        results[term] = result
    }

    /// The next search for `term` will not finish until `release(_:)` is called.
    /// It deliberately ignores cancellation, like a response that arrives late.
    func hold(_ term: String) {
        heldTerms.insert(term)
    }

    func release(_ term: String) {
        pendingReleases.removeValue(forKey: term)?.resume()
    }

    func execute(term: String) async throws -> [Song] {
        executedTerms.append(term)

        if heldTerms.contains(term) {
            await withCheckedContinuation { continuation in
                pendingReleases[term] = continuation
                startedContinuation.yield(term)
            }
        } else {
            startedContinuation.yield(term)
        }

        return try results[term, default: .success([])].get()
    }
}

extension Song {
    static func stub(id: Int, title: String = "Song") -> Song {
        Song(id: id, title: title, artistName: "Artist")
    }
}
