import Foundation
public import SearchDomain

public protocol SongRemoteDataSource: Sendable {
    func searchSongs(term: String) async throws -> [Song]
}

public struct ITunesSongRemoteDataSource: SongRemoteDataSource {
    private let httpClient: any HTTPClient
    private let endpoint: ITunesSearchEndpoint

    public init(httpClient: any HTTPClient, endpoint: ITunesSearchEndpoint = ITunesSearchEndpoint()) {
        self.httpClient = httpClient
        self.endpoint = endpoint
    }

    public func searchSongs(term: String) async throws -> [Song] {
        let request = endpoint.searchSongsRequest(term: term)
        let (data, response) = try await httpClient.data(for: request)

        guard (200..<300).contains(response.statusCode) else {
            throw HTTPError.unacceptableStatusCode(response.statusCode)
        }

        return try await Self.decodeSongs(from: data)
    }

    /// Async functions run on the caller's actor by default (`NonisolatedNonsendingByDefault`),
    /// which here is the main actor. Decoding a large payload is moved off it explicitly.
    @concurrent
    private static func decodeSongs(from data: Data) async throws -> [Song] {
        let payload = try JSONDecoder().decode(ITunesSearchResponseDTO.self, from: data)
        return payload.results.compactMap { $0.toDomain() }
    }
}
