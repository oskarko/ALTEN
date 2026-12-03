import Foundation
import SearchData
import SearchDomain
import Testing

@Suite("DefaultSongRepository")
struct DefaultSongRepositoryTests {
    private let clock = ManualClock()
    private let timeToLive: Duration = .seconds(300)

    private func makeSUT(
        results: [Result<[Song], any Error>] = [.success([.stub()])]
    ) -> (sut: DefaultSongRepository, remote: SongRemoteDataSourceSpy) {
        let remote = SongRemoteDataSourceSpy(results: results)
        let cache = InMemoryExpiringCache<String, [Song]>(timeToLive: timeToLive, now: { [clock] in clock.now })
        return (DefaultSongRepository(remoteDataSource: remote, cache: cache), remote)
    }

    private func query(_ term: String) throws -> SearchQuery {
        try #require(SearchQuery(term))
    }

    // MARK: - Cache

    @Test(.tags(.cache))
    func `The first search goes to the network`() async throws {
        let songs = [Song.stub(id: 1)]
        let (sut, remote) = makeSUT(results: [.success(songs)])

        let result = try await sut.searchSongs(matching: query("queen"))

        #expect(result == songs)
        #expect(await remote.requestedTerms == ["queen"])
    }

    @Test(.tags(.cache))
    func `A repeated search within the time to live is served from cache`() async throws {
        let songs = [Song.stub(id: 1)]
        let (sut, remote) = makeSUT(results: [.success(songs)])
        _ = try await sut.searchSongs(matching: query("queen"))

        clock.advance(by: timeToLive - .seconds(1))
        let result = try await sut.searchSongs(matching: query("queen"))

        #expect(result == songs)
        #expect(await remote.requestedTerms.count == 1)
    }

    @Test(.tags(.cache))
    func `An expired entry is fetched again and the cache is refreshed`() async throws {
        let oldSongs = [Song.stub(id: 1)]
        let newSongs = [Song.stub(id: 2)]
        let (sut, remote) = makeSUT(results: [.success(oldSongs), .success(newSongs)])
        _ = try await sut.searchSongs(matching: query("queen"))

        clock.advance(by: timeToLive)
        let refreshed = try await sut.searchSongs(matching: query("queen"))
        let cached = try await sut.searchSongs(matching: query("queen"))

        #expect(refreshed == newSongs)
        #expect(cached == newSongs)
        #expect(await remote.requestedTerms.count == 2)
    }

    @Test(.tags(.cache))
    func `Queries differing only in letter case share the cache entry`() async throws {
        let (sut, remote) = makeSUT()

        _ = try await sut.searchSongs(matching: query("Queen"))
        _ = try await sut.searchSongs(matching: query("QUEEN"))

        #expect(await remote.requestedTerms == ["Queen"])
    }

    @Test(.tags(.cache))
    func `Different queries are cached separately`() async throws {
        let queenSongs = [Song.stub(id: 1)]
        let abbaSongs = [Song.stub(id: 2)]
        let (sut, remote) = makeSUT(results: [.success(queenSongs), .success(abbaSongs)])

        let queen = try await sut.searchSongs(matching: query("queen"))
        let abba = try await sut.searchSongs(matching: query("abba"))

        #expect(queen == queenSongs)
        #expect(abba == abbaSongs)
        #expect(await remote.requestedTerms == ["queen", "abba"])
    }

    @Test(.tags(.cache))
    func `Empty results are cached too`() async throws {
        let (sut, remote) = makeSUT(results: [.success([])])

        _ = try await sut.searchSongs(matching: query("zzqqxx"))
        _ = try await sut.searchSongs(matching: query("zzqqxx"))

        #expect(await remote.requestedTerms.count == 1)
    }

    @Test(.tags(.cache, .errorHandling))
    func `Failed requests are not cached`() async throws {
        let songs = [Song.stub()]
        let (sut, remote) = makeSUT(results: [.failure(URLError(.notConnectedToInternet)), .success(songs)])

        await #expect(throws: SongSearchError.self) {
            try await sut.searchSongs(matching: query("queen"))
        }
        let result = try await sut.searchSongs(matching: query("queen"))

        #expect(result == songs)
        #expect(await remote.requestedTerms.count == 2)
    }

    // MARK: - Errors

    @Test(
        .tags(.errorHandling),
        arguments: [
            (URLError(.notConnectedToInternet) as any Error, SongSearchError.connectivity),
            (URLError(.timedOut) as any Error, SongSearchError.connectivity),
            (DecodingError.dataCorrupted(.init(codingPath: [], debugDescription: "")) as any Error, SongSearchError.invalidResponse)
        ]
    )
    func `Data errors are translated into domain errors`(dataError: any Error, expectedError: SongSearchError) async throws {
        let (sut, _) = makeSUT(results: [.failure(dataError)])

        await #expect(throws: expectedError) {
            try await sut.searchSongs(matching: query("queen"))
        }
    }

    @Test(.tags(.errorHandling))
    func `Error status codes are reported as an unavailable service`() async throws {
        let remote = ITunesSongRemoteDataSource(httpClient: HTTPClientSpy(statusCode: 503, data: Data()))
        let cache = InMemoryExpiringCache<String, [Song]>(timeToLive: timeToLive)
        let sut = DefaultSongRepository(remoteDataSource: remote, cache: cache)

        await #expect(throws: SongSearchError.serviceUnavailable) {
            try await sut.searchSongs(matching: query("queen"))
        }
    }

    @Test(.tags(.cancellation))
    func `Cancellation is propagated untouched and nothing is cached`() async throws {
        let (sut, remote) = makeSUT(results: [.failure(CancellationError()), .success([.stub()])])

        await #expect(throws: CancellationError.self) {
            try await sut.searchSongs(matching: query("queen"))
        }
        _ = try await sut.searchSongs(matching: query("queen"))

        #expect(await remote.requestedTerms.count == 2)
    }
}
