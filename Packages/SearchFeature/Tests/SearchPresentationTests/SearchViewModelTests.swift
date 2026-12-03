import Foundation
@testable import SearchPresentation
import SearchDomain
import Testing

@Suite("SearchViewModel", .timeLimit(.minutes(1)))
struct SearchViewModelTests {
    private let useCase = SearchSongsUseCaseStub()

    private func makeSUT(debounceInterval: Duration = .zero) -> SearchViewModel {
        SearchViewModel(searchSongs: useCase, debounceInterval: debounceInterval)
    }

    /// Searches `term` and waits until its first page is shown.
    private func makeSUT(showingResultsFor term: String) async -> SearchViewModel {
        let sut = makeSUT()
        sut.query = term
        await sut.searchTask?.value
        return sut
    }

    @Test
    func `Starts idle`() {
        #expect(makeSUT().state == .idle)
    }

    @Test
    func `Shows the songs found`() async {
        await useCase.setResult(.success(.stub(ids: 1...2)), for: "queen")

        let sut = await makeSUT(showingResultsFor: "queen")

        #expect(sut.state.songIDs == [1, 2])
        #expect(sut.state.results?.term == "queen")
    }

    @Test
    func `Shows the loading state while searching`() {
        let sut = makeSUT()

        sut.query = "queen"

        #expect(sut.state == .loading)
    }

    @Test
    func `Shows the empty state when nothing is found`() async {
        await useCase.setResult(.success(.empty), for: "zzqqxx")

        let sut = await makeSUT(showingResultsFor: "zzqqxx")

        #expect(sut.state == .empty(term: "zzqqxx"))
    }

    @Test(arguments: [
        (SongSearchError.connectivity as any Error, SearchFailure.connectivity),
        (SongSearchError.serviceUnavailable as any Error, .serviceUnavailable),
        (SongSearchError.invalidResponse as any Error, .unknown),
        (URLError(.badURL) as any Error, .unknown)
    ])
    func `Explains why the search failed`(error: any Error, expectedFailure: SearchFailure) async {
        await useCase.setResult(.failure(error), for: "queen")

        let sut = await makeSUT(showingResultsFor: "queen")

        #expect(sut.state == .failed(expectedFailure))
    }

    @Test
    func `Retrying after a failure runs the search again`() async {
        await useCase.setResult(.failure(SongSearchError.connectivity), for: "queen")
        let sut = await makeSUT(showingResultsFor: "queen")

        await useCase.setResult(.success(.stub(ids: 1...1)), for: "queen")
        sut.retry()
        await sut.searchTask?.value

        #expect(sut.state.songIDs == [1])
        #expect(await useCase.executedTerms == ["queen", "queen"])
    }

    @Test
    func `Searches the normalized term`() async {
        _ = await makeSUT(showingResultsFor: "  daft   punk ")

        #expect(await useCase.executedRequests == [.init(term: "daft punk", page: 0)])
    }

    @Test
    func `Changing only the spacing keeps the current results`() async {
        await useCase.setResult(.success(.stub(ids: 1...2)), for: "daft punk")
        let sut = await makeSUT(showingResultsFor: "daft punk")

        sut.query = "daft punk "
        sut.query = " daft  punk "

        #expect(sut.state.songIDs == [1, 2])
        #expect(await useCase.executedTerms == ["daft punk"])
    }

    @Test
    func `A search waits for the debounce and runs only the last query`() async {
        await useCase.setResult(.success(.stub(ids: 1...1)), for: "queen")
        let sut = makeSUT(debounceInterval: .milliseconds(20))

        sut.query = "q"
        sut.query = "que"
        sut.query = "queen"
        await sut.searchTask?.value

        #expect(sut.state.songIDs == [1])
        #expect(await useCase.executedTerms == ["queen"])
    }

    @Test(.tags(.cancellation))
    func `A cancellation the search did not ask for is reported as a failure`() async {
        await useCase.setResult(.failure(CancellationError()), for: "queen")

        let sut = await makeSUT(showingResultsFor: "queen")

        #expect(sut.state == .failed(.unknown))
    }

    @Test
    func `A blank query goes back to idle without searching`() async {
        let sut = makeSUT()

        sut.query = "   "

        #expect(sut.state == .idle)
        #expect(sut.searchTask == nil)
        #expect(await useCase.executedTerms.isEmpty)
    }

    // MARK: - Pagination

    @Test(.tags(.pagination), arguments: [
        (true, SearchResults.Pagination.available),
        (false, .complete)
    ])
    func `The first page says whether more results can be loaded`(hasMore: Bool, expected: SearchResults.Pagination) async {
        await useCase.setResult(.success(.stub(ids: 1...2, hasMore: hasMore)), for: "queen")

        let sut = await makeSUT(showingResultsFor: "queen")

        #expect(sut.state.results?.pagination == expected)
    }

    @Test(.tags(.pagination))
    func `Loading the next page appends its songs`() async {
        await useCase.setResult(.success(.stub(ids: 1...2, hasMore: true)), for: "queen")
        await useCase.setResult(.success(.stub(ids: 3...4, hasMore: true)), for: "queen", page: 1)
        let sut = await makeSUT(showingResultsFor: "queen")

        sut.loadNextPage()
        await sut.searchTask?.value

        #expect(sut.state.songIDs == [1, 2, 3, 4])
        #expect(sut.state.results?.pagination == .available)
        #expect(await useCase.executedRequests == [.init(term: "queen", page: 0), .init(term: "queen", page: 1)])
    }

    @Test(.tags(.pagination))
    func `The last page completes the results`() async {
        await useCase.setResult(.success(.stub(ids: 1...2, hasMore: true)), for: "queen")
        await useCase.setResult(.success(.stub(ids: 3...3, hasMore: false)), for: "queen", page: 1)
        let sut = await makeSUT(showingResultsFor: "queen")

        sut.loadNextPage()
        await sut.searchTask?.value
        sut.loadNextPage()
        await sut.searchTask?.value

        #expect(sut.state.results?.pagination == .complete)
        #expect(await useCase.executedRequests.count == 2)
    }

    @Test(.tags(.pagination))
    func `Asking for the next page while it loads does not request it twice`() async {
        await useCase.setResult(.success(.stub(ids: 1...2, hasMore: true)), for: "queen")
        await useCase.hold("queen", page: 1)
        let sut = await makeSUT(showingResultsFor: "queen")
        var startedRequests = useCase.startedRequests.makeAsyncIterator()
        _ = await startedRequests.next()

        sut.loadNextPage()
        let nextPageRequest = sut.searchTask
        _ = await startedRequests.next()
        sut.loadNextPage()

        #expect(sut.state.results?.pagination == .loading)
        #expect(sut.searchTask == nextPageRequest)
        await useCase.release("queen", page: 1)
        await nextPageRequest?.value
        #expect(await useCase.executedRequests.count == 2)
    }

    @Test(.tags(.pagination))
    func `A failed page keeps the songs shown and can be retried`() async {
        await useCase.setResult(.success(.stub(ids: 1...2, hasMore: true)), for: "queen")
        await useCase.setResult(.failure(SongSearchError.connectivity), for: "queen", page: 1)
        let sut = await makeSUT(showingResultsFor: "queen")

        sut.loadNextPage()
        await sut.searchTask?.value
        #expect(sut.state.songIDs == [1, 2])
        #expect(sut.state.results?.pagination == .failed)

        await useCase.setResult(.success(.stub(ids: 3...3)), for: "queen", page: 1)
        sut.loadNextPage()
        await sut.searchTask?.value
        #expect(sut.state.songIDs == [1, 2, 3])
    }

    @Test(.tags(.pagination))
    func `A first page left empty by filtering still loads the next pages`() async {
        await useCase.setResult(.success(SongPage(songs: [], hasMore: true)), for: "queen")
        await useCase.setResult(.success(.stub(ids: 1...2)), for: "queen", page: 1)
        let sut = await makeSUT(showingResultsFor: "queen")
        #expect(sut.state.results?.pagination == .available)

        sut.loadNextPage()
        await sut.searchTask?.value

        #expect(sut.state.songIDs == [1, 2])
    }

    @Test(.tags(.pagination))
    func `Songs already shown are not repeated`() async {
        await useCase.setResult(.success(.stub(ids: 1...3, hasMore: true)), for: "queen")
        await useCase.setResult(.success(.stub(ids: 3...5)), for: "queen", page: 1)
        let sut = await makeSUT(showingResultsFor: "queen")

        sut.loadNextPage()
        await sut.searchTask?.value

        #expect(sut.state.songIDs == [1, 2, 3, 4, 5])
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
        await useCase.setResult(.success(.stub(ids: 1...1)), for: "queen")
        await useCase.setResult(.success(.stub(ids: 2...2)), for: "abba")
        await useCase.hold("queen")
        let sut = makeSUT()
        var startedRequests = useCase.startedRequests.makeAsyncIterator()

        sut.query = "queen"
        let firstSearch = sut.searchTask
        #expect(await startedRequests.next()?.term == "queen")

        sut.query = "abba"
        await sut.searchTask?.value
        #expect(firstSearch?.isCancelled == true)
        #expect(sut.state.songIDs == [2])

        // The first response arrives late: it must be discarded.
        await useCase.release("queen")
        await firstSearch?.value
        #expect(sut.state.songIDs == [2])
    }

    @Test(.tags(.cancellation, .pagination))
    func `A new search cancels the page in flight and its songs are never appended`() async {
        await useCase.setResult(.success(.stub(ids: 1...2, hasMore: true)), for: "queen")
        await useCase.setResult(.success(.stub(ids: 3...4)), for: "queen", page: 1)
        await useCase.setResult(.success(.stub(ids: 9...9)), for: "abba")
        await useCase.hold("queen", page: 1)
        let sut = await makeSUT(showingResultsFor: "queen")
        var startedRequests = useCase.startedRequests.makeAsyncIterator()
        _ = await startedRequests.next()

        sut.loadNextPage()
        let nextPageRequest = sut.searchTask
        _ = await startedRequests.next()
        sut.query = "abba"
        await sut.searchTask?.value

        await useCase.release("queen", page: 1)
        await nextPageRequest?.value
        #expect(nextPageRequest?.isCancelled == true)
        #expect(sut.state.songIDs == [9])
        #expect(sut.state.results?.term == "abba")
    }

    @Test(.tags(.cancellation))
    func `Clearing the query cancels the search in flight`() async {
        await useCase.setResult(.success(.stub(ids: 1...1)), for: "queen")
        await useCase.hold("queen")
        let sut = makeSUT()
        var startedRequests = useCase.startedRequests.makeAsyncIterator()

        sut.query = "queen"
        let search = sut.searchTask
        _ = await startedRequests.next()

        sut.query = ""
        await useCase.release("queen")
        await search?.value

        #expect(search?.isCancelled == true)
        #expect(sut.state == .idle)
    }
}

extension SearchViewModel.State {
    var results: SearchResults? {
        guard case .loaded(let results) = self else { return nil }
        return results
    }

    var songIDs: [Int]? {
        results?.songs.map(\.id)
    }
}
