import Foundation
@testable import SearchData
import SearchDomain
import Testing

@Suite("ITunesSongRemoteDataSource", .tags(.networking))
struct ITunesSongRemoteDataSourceTests {
    /// The fixture holds three items: two complete songs and one without an id.
    private func makeSUT(pageSize: Int = 50) throws -> (sut: ITunesSongRemoteDataSource, httpClient: HTTPClientSpy) {
        let httpClient = HTTPClientSpy(statusCode: 200, data: try Fixtures.searchSongsResponse())
        let endpoint = ITunesSearchEndpoint(countryCode: "ES", pageSize: pageSize)
        return (ITunesSongRemoteDataSource(httpClient: httpClient, endpoint: endpoint), httpClient)
    }

    private func queryItems(of request: URLRequest?) throws -> [String: String?] {
        let url = try #require(request?.url)
        let components = try #require(URLComponents(url: url, resolvingAgainstBaseURL: false))
        return Dictionary(uniqueKeysWithValues: (components.queryItems ?? []).map { ($0.name, $0.value) })
    }

    @Test
    func `Builds the search request with the expected parameters`() async throws {
        let (sut, httpClient) = try makeSUT(pageSize: 25)

        _ = try await sut.searchSongs(term: "daft punk", page: 0)

        let request = try #require(await httpClient.requests.first)
        let queryItems = try queryItems(of: request)
        #expect(request.httpMethod == "GET")
        #expect(request.url?.host() == "itunes.apple.com")
        #expect(request.url?.path() == "/search")
        #expect(queryItems["term"] == "daft punk")
        #expect(queryItems["media"] == "music")
        #expect(queryItems["entity"] == "song")
        #expect(queryItems["country"] == "ES")
        #expect(queryItems["limit"] == "25")
    }

    @Test
    func `Decodes the response and discards incomplete items`() async throws {
        let (sut, _) = try makeSUT()

        let page = try await sut.searchSongs(term: "bohemian rhapsody", page: 0)

        #expect(page.songs.map(\.id) == [6781027645, 1139338814])
    }

    @Test
    func `Maps every field of a complete item`() async throws {
        let (sut, _) = try makeSUT()

        let song = try #require(try await sut.searchSongs(term: "bohemian rhapsody", page: 0).songs.first)

        #expect(song.title == "Bohemian Rhapsody")
        #expect(song.artistName == "Queen")
        #expect(song.albumName == "Bohemian Rhapsody (The Original Soundtrack)")
        #expect(song.genre == "Rock")
        #expect(song.releaseDate == Date(timeIntervalSince1970: 183_988_800))
        #expect(song.duration == .milliseconds(354_947))
        #expect(song.price == Price(amount: Decimal(string: "1.29")!, currencyCode: "EUR"))
        #expect(song.artwork?.thumbnailURL.lastPathComponent == "100x100bb.jpg")
        #expect(song.artwork?.largeURL.lastPathComponent == "600x600bb.jpg")
        #expect(song.artwork?.largeURL.deletingLastPathComponent() == song.artwork?.thumbnailURL.deletingLastPathComponent())
        #expect(song.storeURL?.host() == "music.apple.com")
    }

    @Test
    func `Optional data that is missing or invalid is left empty`() async throws {
        let (sut, _) = try makeSUT()

        let song = try #require(try await sut.searchSongs(term: "bohemian rhapsody", page: 0).songs.last)

        #expect(song.price == nil)
        #expect(song.releaseDate == nil)
        #expect(song.artwork == nil)
        #expect(song.duration == nil)
    }

    // MARK: - Pagination

    @Test(arguments: [(0, "50"), (1, "100"), (3, "200")])
    func `Each page asks for every result up to its end`(page: Int, expectedLimit: String) async throws {
        let (sut, httpClient) = try makeSUT()

        _ = try await sut.searchSongs(term: "queen", page: page)

        #expect(try queryItems(of: await httpClient.requests.first)["limit"] == expectedLimit)
    }

    @Test
    func `A later page only returns the results after the previous pages`() async throws {
        let (sut, _) = try makeSUT(pageSize: 1)

        let page = try await sut.searchSongs(term: "queen", page: 1)

        #expect(page.songs.map(\.id) == [1139338814])
    }

    @Test
    func `A full response means there may be more results`() async throws {
        let sut = ITunesSongRemoteDataSource(httpClient: HTTPClientSpy(statusCode: 200, data: Fixtures.searchSongsResponse(count: 50)))

        let page = try await sut.searchSongs(term: "queen", page: 0)

        #expect(page.songs.count == 50)
        #expect(page.hasMore)
    }

    @Test
    func `A short response is the last page`() async throws {
        let sut = ITunesSongRemoteDataSource(httpClient: HTTPClientSpy(statusCode: 200, data: Fixtures.searchSongsResponse(count: 80)))

        let page = try await sut.searchSongs(term: "queen", page: 1)

        #expect(page.songs.map(\.id) == Array(51...80))
        #expect(!page.hasMore)
    }

    @Test
    func `The page that reaches the API maximum is the last one`() async throws {
        let sut = ITunesSongRemoteDataSource(httpClient: HTTPClientSpy(statusCode: 200, data: Fixtures.searchSongsResponse(count: 200)))

        let page = try await sut.searchSongs(term: "queen", page: 3)

        #expect(page.songs.map(\.id) == Array(151...200))
        #expect(!page.hasMore)
    }

    @Test
    func `Pages beyond the API maximum are empty and make no request`() async throws {
        let (sut, httpClient) = try makeSUT()

        let page = try await sut.searchSongs(term: "queen", page: 4)

        #expect(page == .empty)
        #expect(await httpClient.requests.isEmpty)
    }

    // MARK: - Errors

    @Test(arguments: [400, 403, 404, 500, 503])
    func `A non successful status code throws`(statusCode: Int) async {
        let sut = ITunesSongRemoteDataSource(httpClient: HTTPClientSpy(statusCode: statusCode, data: Data()))

        await #expect(throws: HTTPError.unacceptableStatusCode(statusCode)) {
            try await sut.searchSongs(term: "queen", page: 0)
        }
    }

    @Test
    func `A malformed field only empties that field, not the whole response`() async throws {
        let json = """
        {"resultCount": 3, "results": [
          {"trackId": 1, "trackName": "One", "artistName": "Artist", "artworkUrl100": "",
           "trackViewUrl": 42, "trackPrice": "1.29", "currency": "EUR", "trackTimeMillis": "long"},
          "not an item",
          {"trackId": 2, "trackName": "Two", "artistName": "Artist", "collectionName": ["wrong type"]}
        ]}
        """
        let sut = ITunesSongRemoteDataSource(httpClient: HTTPClientSpy(statusCode: 200, data: Data(json.utf8)))

        let songs = try await sut.searchSongs(term: "queen", page: 0).songs

        #expect(songs.map(\.id) == [1, 2])
        #expect(songs[0].artwork == nil)
        #expect(songs[0].storeURL == nil)
        #expect(songs[0].price == nil)
        #expect(songs[0].duration == nil)
        #expect(songs[1].albumName == nil)
    }

    @Test
    func `A malformed body throws a decoding error`() async {
        let sut = ITunesSongRemoteDataSource(httpClient: HTTPClientSpy(statusCode: 200, data: Data("{}".utf8)))

        await #expect(throws: DecodingError.self) {
            try await sut.searchSongs(term: "queen", page: 0)
        }
    }
}
