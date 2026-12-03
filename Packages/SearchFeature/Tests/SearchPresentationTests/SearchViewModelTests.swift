@testable import SearchPresentation
import SearchDomain
import Testing

@Suite("SearchViewModel", .timeLimit(.minutes(1)))
struct SearchViewModelTests {
    private let useCase = SearchSongsUseCaseStub()

    private func makeSUT(debounceInterval: Duration = .zero) -> SearchViewModel {
        SearchViewModel(searchSongs: useCase, debounceInterval: debounceInterval)
    }

    @Test
    func `Starts idle`() {
        #expect(makeSUT().state == .idle)
    }

    @Test
    func `Shows the songs found`() async {
        let songs = [Song.stub(id: 1), Song.stub(id: 2)]
        await useCase.setResult(.success(songs), for: "queen")
        let sut = makeSUT()

        sut.query = "queen"
        await sut.searchTask?.value

        #expect(sut.state == .loaded(songs))
    }

    @Test
    func `Shows the loading state while searching`() {
        let sut = makeSUT()

        sut.query = "queen"

        #expect(sut.state == .loading)
    }

    @Test
    func `Shows the empty state when nothing is found`() async {
        await useCase.setResult(.success([]), for: "zzqqxx")
        let sut = makeSUT()

        sut.query = "zzqqxx"
        await sut.searchTask?.value

        #expect(sut.state == .empty(term: "zzqqxx"))
    }

    @Test(arguments: [SongSearchError.connectivity, .serviceUnavailable, .invalidResponse])
    func `Shows a message when the search fails`(error: SongSearchError) async throws {
        await useCase.setResult(.failure(error), for: "queen")
        let sut = makeSUT()

        sut.query = "queen"
        await sut.searchTask?.value

        guard case .failed(let message) = sut.state else {
            Issue.record("Expected a failed state, got \(sut.state)")
            return
        }
        #expect(!message.isEmpty)
    }

    @Test
    func `Retrying after a failure runs the search again`() async {
        let songs = [Song.stub(id: 1)]
        await useCase.setResult(.failure(SongSearchError.connectivity), for: "queen")
        let sut = makeSUT()
        sut.query = "queen"
        await sut.searchTask?.value

        await useCase.setResult(.success(songs), for: "queen")
        sut.retry()
        await sut.searchTask?.value

        #expect(sut.state == .loaded(songs))
        #expect(await useCase.executedTerms == ["queen", "queen"])
    }

    @Test
    func `Searches the normalized term`() async {
        let sut = makeSUT()

        sut.query = "  daft   punk "
        await sut.searchTask?.value

        #expect(await useCase.executedTerms == ["daft punk"])
    }

    @Test
    func `A blank query goes back to idle without searching`() async {
        let sut = makeSUT()

        sut.query = "   "

        #expect(sut.state == .idle)
        #expect(sut.searchTask == nil)
        #expect(await useCase.executedTerms.isEmpty)
    }

    // MARK: - Cancellation

    @Test(.tags(.cancellation))
    func `Typing quickly only searches the last query`() async {
        let sut = makeSUT(debounceInterval: .seconds(60))

        sut.query = "q"
        sut.query = "qu"
        sut.query = "que"
        sut.submit()
        await sut.searchTask?.value

        #expect(await useCase.executedTerms == ["que"])
    }

    @Test(.tags(.cancellation))
    func `A new search cancels the one in flight and its results are never shown`() async {
        let staleSongs = [Song.stub(id: 1, title: "Stale")]
        let freshSongs = [Song.stub(id: 2, title: "Fresh")]
        await useCase.setResult(.success(staleSongs), for: "queen")
        await useCase.setResult(.success(freshSongs), for: "abba")
        await useCase.hold("queen")
        let sut = makeSUT()
        var startedSearches = useCase.startedSearches.makeAsyncIterator()

        sut.query = "queen"
        let firstSearch = sut.searchTask
        #expect(await startedSearches.next() == "queen")

        sut.query = "abba"
        await sut.searchTask?.value
        #expect(firstSearch?.isCancelled == true)
        #expect(sut.state == .loaded(freshSongs))

        // The first response arrives late: it must be discarded.
        await useCase.release("queen")
        await firstSearch?.value
        #expect(sut.state == .loaded(freshSongs))
    }

    @Test(.tags(.cancellation))
    func `Clearing the query cancels the search in flight`() async {
        await useCase.setResult(.success([.stub(id: 1)]), for: "queen")
        await useCase.hold("queen")
        let sut = makeSUT()
        var startedSearches = useCase.startedSearches.makeAsyncIterator()

        sut.query = "queen"
        let search = sut.searchTask
        _ = await startedSearches.next()

        sut.query = ""
        await useCase.release("queen")
        await search?.value

        #expect(search?.isCancelled == true)
        #expect(sut.state == .idle)
    }
}
