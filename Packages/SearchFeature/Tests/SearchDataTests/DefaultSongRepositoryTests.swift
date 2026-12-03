import Foundation
import SearchData
import SearchDomain
import Testing

@Suite("DefaultSongRepository")
struct DefaultSongRepositoryTests {
    private let clock = ManualClock()
    private let timeToLive: Duration = .seconds(300)

    private func makeSUT(
        results: [Result<SongPage, any Error>] = [.success(.stub(ids: 1))]
    ) -> (sut: DefaultSongRepository, remote: SongRemoteDataSourceSpy) {
        let remote = SongRemoteDataSourceSpy(results: results)
        let cache = InMemoryExpiringCache<SongSearchCacheKey, SongPage>(timeToLive: timeToLive, now: { [clock] in clock.now })
        return (DefaultSongRepository(remoteDataSource: remote, cache: cache), remote)
    }

    private func query(_ term: String) throws -> SearchQuery {
        try #require(SearchQuery(term))
    }

    // MARK: - Cache

    @Test(.tags(.cache))
    func `The first search goes to the network`() async throws {
        let songs = SongPage.stub(ids: 1)
        let (sut, remote) = makeSUT(results: [.success(songs)])

        let result = try await sut.searchSongs(matching: query("queen"), page: 0)

        #expect(result == songs)
        #expect(await remote.requestedTerms == ["queen"])
    }

    @Test(.tags(.cache))
    func `A repeated search within the time to live is served from cache`() async throws {
        let songs = SongPage.stub(ids: 1)
        let (sut, remote) = makeSUT(results: [.success(songs)])
        _ = try await sut.searchSongs(matching: query("queen"), page: 0)

        clock.advance(by: timeToLive - .seconds(1))
        let result = try await sut.searchSongs(matching: query("queen"), page: 0)

        #expect(result == songs)
        #expect(await remote.requestedTerms.count == 1)
    }

    @Test(.tags(.cache))
    func `An expired entry is fetched again and the cache is refreshed`() async throws {
        let oldSongs = SongPage.stub(ids: 1)
        let newSongs = SongPage.stub(ids: 2)
        let (sut, remote) = makeSUT(results: [.success(oldSongs), .success(newSongs)])
        _ = try await sut.searchSongs(matching: query("queen"), page: 0)

        clock.advance(by: timeToLive)
        let refreshed = try await sut.searchSongs(matching: query("queen"), page: 0)
        let cached = try await sut.searchSongs(matching: query("queen"), page: 0)

        #expect(refreshed == newSongs)
        #expect(cached == newSongs)
        #expect(await remote.requestedTerms.count == 2)
    }

    @Test(.tags(.cache))
    func `Queries differing only in letter case share the cache entry`() async throws {
        let (sut, remote) = makeSUT()

        _ = try await sut.searchSongs(matching: query("Queen"), page: 0)
        _ = try await sut.searchSongs(matching: query("QUEEN"), page: 0)

        #expect(await remote.requestedTerms == ["Queen"])
    }

    @Test(.tags(.cache))
    func `Different queries are cached separately`() async throws {
        let queenSongs = SongPage.stub(ids: 1)
        let abbaSongs = SongPage.stub(ids: 2)
        let (sut, remote) = makeSUT(results: [.success(queenSongs), .success(abbaSongs)])

        let queen = try await sut.searchSongs(matching: query("queen"), page: 0)
        let abba = try await sut.searchSongs(matching: query("abba"), page: 0)

        #expect(queen == queenSongs)
        #expect(abba == abbaSongs)
        #expect(await remote.requestedTerms == ["queen", "abba"])
    }

    @Test(.tags(.cache))
    func `Empty results are cached too`() async throws {
        let (sut, remote) = makeSUT(results: [.success(.empty)])

        _ = try await sut.searchSongs(matching: query("zzqqxx"), page: 0)
        _ = try await sut.searchSongs(matching: query("zzqqxx"), page: 0)

        #expect(await remote.requestedTerms.count == 1)
    }

    @Test(.tags(.cache))
    func `Each page is fetched and cached on its own`() async throws {
        let firstPage = SongPage.stub(ids: 1, hasMore: true)
        let secondPage = SongPage.stub(ids: 2)
        let (sut, remote) = makeSUT(results: [.success(firstPage), .success(secondPage)])

        let first = try await sut.searchSongs(matching: query("queen"), page: 0)
        let second = try await sut.searchSongs(matching: query("queen"), page: 1)
        let cachedFirst = try await sut.searchSongs(matching: query("Queen"), page: 0)

        #expect(first == firstPage)
        #expect(second == secondPage)
        #expect(cachedFirst == firstPage)
        #expect(await remote.requests == [.init(term: "queen", page: 0), .init(term: "queen", page: 1)])
    }

    @Test(.tags(.cache, .errorHandling))
    func `Failed requests are not cached`() async throws {
        let songs = SongPage.stub(ids: 1)
        let (sut, remote) = makeSUT(results: [.failure(URLError(.notConnectedToInternet)), .success(songs)])

        await #expect(throws: SongSearchError.self) {
            try await sut.searchSongs(matching: query("queen"), page: 0)
        }
        let result = try await sut.searchSongs(matching: query("queen"), page: 0)

        #expect(result == songs)
        #expect(await remote.requestedTerms.count == 2)
    }

    // MARK: - Errors

    @Test(
        .tags(.errorHandling),
        arguments: [
            (URLError(.notConnectedToInternet) as any Error, SongSearchError.connectivity),
            (URLError(.timedOut) as any Error, SongSearchError.connectivity),
            (URLError(.networkConnectionLost) as any Error, SongSearchError.connectivity),
            (URLError(.secureConnectionFailed) as any Error, SongSearchError.serviceUnavailable),
            (URLError(.badServerResponse) as any Error, SongSearchError.serviceUnavailable),
            (DecodingError.dataCorrupted(.init(codingPath: [], debugDescription: "")) as any Error, SongSearchError.invalidResponse)
        ]
    )
    func `Data errors are translated into domain errors`(dataError: any Error, expectedError: SongSearchError) async throws {
        let (sut, _) = makeSUT(results: [.failure(dataError)])

        await #expect(throws: expectedError) {
            try await sut.searchSongs(matching: query("queen"), page: 0)
        }
    }

    @Test(.tags(.errorHandling))
    func `Error status codes are reported as an unavailable service`() async throws {
        let remote = ITunesSongRemoteDataSource(httpClient: HTTPClientSpy(statusCode: 503, data: Data()))
        let cache = InMemoryExpiringCache<SongSearchCacheKey, SongPage>(timeToLive: timeToLive)
        let sut = DefaultSongRepository(remoteDataSource: remote, cache: cache)

        await #expect(throws: SongSearchError.serviceUnavailable) {
            try await sut.searchSongs(matching: query("queen"), page: 0)
        }
    }

    @Test(.tags(.cancellation))
    func `Cancellation is propagated untouched and nothing is cached`() async throws {
        let (sut, remote) = makeSUT(results: [.failure(CancellationError()), .success(.stub(ids: 1))])

        await #expect(throws: CancellationError.self) {
            try await sut.searchSongs(matching: query("queen"), page: 0)
        }
        _ = try await sut.searchSongs(matching: query("queen"), page: 0)

        #expect(await remote.requestedTerms.count == 2)
    }
}
