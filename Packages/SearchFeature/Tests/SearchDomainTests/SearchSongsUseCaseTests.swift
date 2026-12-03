import SearchDomain
import Testing

@Suite("SearchSongsUseCase")
struct SearchSongsUseCaseTests {
    @Test
    func `Returns the page provided by the repository`() async throws {
        let page = SongPage(songs: [.stub(id: 1), .stub(id: 2)], hasMore: true)
        let repository = SongRepositoryMock(result: .success(page))
        let sut = DefaultSearchSongsUseCase(repository: repository)

        let result = try await sut.execute(term: "queen", page: 0)

        #expect(result == page)
    }

    @Test(arguments: [0, 1, 3])
    func `Asks the repository for the requested page`(page: Int) async throws {
        let repository = SongRepositoryMock()
        let sut = DefaultSearchSongsUseCase(repository: repository)

        _ = try await sut.execute(term: "queen", page: page)

        #expect(await repository.receivedRequests == [.init(term: "queen", page: page)])
    }

    @Test
    func `Sends a normalized query to the repository`() async throws {
        let repository = SongRepositoryMock()
        let sut = DefaultSearchSongsUseCase(repository: repository)

        _ = try await sut.execute(term: "  daft    punk ", page: 0)

        #expect(await repository.receivedRequests.map(\.term) == ["daft punk"])
    }

    @Test
    func `A blank term returns an empty page without hitting the repository`() async throws {
        let repository = SongRepositoryMock(result: .success(SongPage(songs: [.stub()], hasMore: true)))
        let sut = DefaultSearchSongsUseCase(repository: repository)

        let result = try await sut.execute(term: "   ", page: 0)

        #expect(result == .empty)
        #expect(await repository.receivedRequests.isEmpty)
    }

    @Test
    func `Repository errors are propagated`() async {
        let repository = SongRepositoryMock(result: .failure(SongSearchError.connectivity))
        let sut = DefaultSearchSongsUseCase(repository: repository)

        await #expect(throws: SongSearchError.connectivity) {
            try await sut.execute(term: "queen", page: 0)
        }
    }

    @Test
    func `Cancellation is propagated`() async {
        let repository = SongRepositoryMock(result: .failure(CancellationError()))
        let sut = DefaultSearchSongsUseCase(repository: repository)

        await #expect(throws: CancellationError.self) {
            try await sut.execute(term: "queen", page: 0)
        }
    }
}
