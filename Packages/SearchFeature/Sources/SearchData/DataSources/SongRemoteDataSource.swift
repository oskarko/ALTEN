import Foundation
public import SearchDomain

public protocol SongRemoteDataSource: Sendable {
    func searchSongs(term: String, page: Int) async throws -> SongPage
}

public struct ITunesSongRemoteDataSource: SongRemoteDataSource {
    private let httpClient: any HTTPClient
    private let endpoint: ITunesSearchEndpoint

    public init(httpClient: any HTTPClient, endpoint: ITunesSearchEndpoint = ITunesSearchEndpoint()) {
        self.httpClient = httpClient
        self.endpoint = endpoint
    }

    /// The API has no offset parameter, but it returns results in a stable order,
    /// so page `n` is the tail of the first `(n + 1) * pageSize` results.
    public func searchSongs(term: String, page: Int) async throws -> SongPage {
        let offset = page * endpoint.pageSize
        let limit = min(offset + endpoint.pageSize, ITunesSearchEndpoint.maximumResultCount)
        guard offset < limit else { return .empty }

        let request = endpoint.searchSongsRequest(term: term, limit: limit)
        let (data, response) = try await httpClient.data(for: request)

        guard (200..<300).contains(response.statusCode) else {
            throw HTTPError.unacceptableStatusCode(response.statusCode)
        }

        let (songs, receivedCount) = try await Self.decodeSongs(from: data, in: offset..<limit)
        // A short response means the API has nothing else for this term.
        let hasMore = receivedCount >= limit && limit < ITunesSearchEndpoint.maximumResultCount
        return SongPage(songs: songs, hasMore: hasMore)
    }

    /// Async functions run on the caller's actor by default (`NonisolatedNonsendingByDefault`),
    /// which here is the main actor. Decoding a large payload is moved off it explicitly.
    @concurrent
    private static func decodeSongs(from data: Data, in range: Range<Int>) async throws -> (songs: [Song], receivedCount: Int) {
        let payload = try JSONDecoder().decode(ITunesSearchResponseDTO.self, from: data)
        let songs = payload.results
            .prefix(range.upperBound)
            .dropFirst(range.lowerBound)
            .compactMap { $0.toDomain() }
        return (songs, payload.results.count)
    }
}
