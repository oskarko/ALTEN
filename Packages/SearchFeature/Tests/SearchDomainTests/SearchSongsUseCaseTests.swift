import SearchDomain
import Testing

@Suite("SearchSongsUseCase")
struct SearchSongsUseCaseTests {
    @Test
    func `Returns the songs provided by the repository`() async throws {
        let songs = [Song.stub(id: 1), Song.stub(id: 2)]
        let repository = SongRepositoryMock(result: .success(songs))
        let sut = DefaultSearchSongsUseCase(repository: repository)

        let result = try await sut.execute(term: "queen")

        #expect(result == songs)
    }

    @Test
    func `Sends a normalized query to the repository`() async throws {
        let repository = SongRepositoryMock()
        let sut = DefaultSearchSongsUseCase(repository: repository)

        _ = try await sut.execute(term: "  daft    punk ")

        #expect(await repository.receivedQueries.map(\.term) == ["daft punk"])
    }

    @Test
    func `A blank term returns no songs without hitting the repository`() async throws {
        let repository = SongRepositoryMock(result: .success([.stub()]))
        let sut = DefaultSearchSongsUseCase(repository: repository)

        let result = try await sut.execute(term: "   ")

        #expect(result.isEmpty)
        #expect(await repository.receivedQueries.isEmpty)
    }

    @Test
    func `Repository errors are propagated`() async {
        let repository = SongRepositoryMock(result: .failure(SongSearchError.connectivity))
        let sut = DefaultSearchSongsUseCase(repository: repository)

        await #expect(throws: SongSearchError.connectivity) {
            try await sut.execute(term: "queen")
        }
    }

    @Test
    func `Cancellation is propagated`() async {
        let repository = SongRepositoryMock(result: .failure(CancellationError()))
        let sut = DefaultSearchSongsUseCase(repository: repository)

        await #expect(throws: CancellationError.self) {
            try await sut.execute(term: "queen")
        }
    }
}
