import Foundation
@testable import SearchData
import SearchDomain
import Testing

@Suite("ITunesSongRemoteDataSource", .tags(.networking))
struct ITunesSongRemoteDataSourceTests {
    @Test
    func `Builds the search request with the expected parameters`() async throws {
        let httpClient = HTTPClientSpy(statusCode: 200, data: try Fixtures.searchSongsResponse())
        let endpoint = ITunesSearchEndpoint(countryCode: "ES", resultLimit: 25)
        let sut = ITunesSongRemoteDataSource(httpClient: httpClient, endpoint: endpoint)

        _ = try await sut.searchSongs(term: "daft punk")

        let request = try #require(await httpClient.requests.first)
        let url = try #require(request.url)
        let components = try #require(URLComponents(url: url, resolvingAgainstBaseURL: false))
        let queryItems = Dictionary(uniqueKeysWithValues: (components.queryItems ?? []).map { ($0.name, $0.value) })

        #expect(request.httpMethod == "GET")
        #expect(components.host == "itunes.apple.com")
        #expect(components.path == "/search")
        #expect(queryItems["term"] == "daft punk")
        #expect(queryItems["media"] == "music")
        #expect(queryItems["entity"] == "song")
        #expect(queryItems["country"] == "ES")
        #expect(queryItems["limit"] == "25")
    }

    @Test
    func `Decodes the response and discards incomplete items`() async throws {
        let httpClient = HTTPClientSpy(statusCode: 200, data: try Fixtures.searchSongsResponse())
        let sut = ITunesSongRemoteDataSource(httpClient: httpClient)

        let songs = try await sut.searchSongs(term: "bohemian rhapsody")

        #expect(songs.map(\.id) == [6781027645, 1139338814])
    }

    @Test
    func `Maps every field of a complete item`() async throws {
        let httpClient = HTTPClientSpy(statusCode: 200, data: try Fixtures.searchSongsResponse())
        let sut = ITunesSongRemoteDataSource(httpClient: httpClient)

        let song = try #require(try await sut.searchSongs(term: "bohemian rhapsody").first)

        #expect(song.title == "Bohemian Rhapsody")
        #expect(song.artistName == "Queen")
        #expect(song.albumName == "Bohemian Rhapsody (The Original Soundtrack)")
        #expect(song.genre == "Rock")
        #expect(song.releaseDate == Date(timeIntervalSince1970: 183_988_800))
        #expect(song.duration == .milliseconds(354_947))
        #expect(song.price == Price(amount: Decimal(string: "1.29")!, currencyCode: "EUR"))
        #expect(song.artwork?.thumbnailURL.lastPathComponent == "100x100bb.jpg")
        #expect(song.artwork?.largeURL.lastPathComponent == "600x600bb.jpg")
        #expect(song.storeURL?.host() == "music.apple.com")
    }

    @Test
    func `Optional data that is missing or invalid is left empty`() async throws {
        let httpClient = HTTPClientSpy(statusCode: 200, data: try Fixtures.searchSongsResponse())
        let sut = ITunesSongRemoteDataSource(httpClient: httpClient)

        let song = try #require(try await sut.searchSongs(term: "bohemian rhapsody").last)

        #expect(song.price == nil)
        #expect(song.releaseDate == nil)
        #expect(song.artwork == nil)
        #expect(song.duration == nil)
    }

    @Test(arguments: [400, 403, 404, 500, 503])
    func `A non successful status code throws`(statusCode: Int) async {
        let sut = ITunesSongRemoteDataSource(httpClient: HTTPClientSpy(statusCode: statusCode, data: Data()))

        await #expect(throws: HTTPError.unacceptableStatusCode(statusCode)) {
            try await sut.searchSongs(term: "queen")
        }
    }

    @Test
    func `A malformed body throws a decoding error`() async {
        let sut = ITunesSongRemoteDataSource(httpClient: HTTPClientSpy(statusCode: 200, data: Data("{}".utf8)))

        await #expect(throws: DecodingError.self) {
            try await sut.searchSongs(term: "queen")
        }
    }
}
