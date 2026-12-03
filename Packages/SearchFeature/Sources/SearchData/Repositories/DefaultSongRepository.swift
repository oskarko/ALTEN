import Foundation
public import SearchDomain

/// Cache-aside repository: a valid cached page is returned without touching the
/// network; otherwise the page is fetched, stored and returned.
public struct DefaultSongRepository: SongRepository {
    private let remoteDataSource: any SongRemoteDataSource
    private let cache: any SongSearchCache

    public init(remoteDataSource: any SongRemoteDataSource, cache: any SongSearchCache) {
        self.remoteDataSource = remoteDataSource
        self.cache = cache
    }

    public func searchSongs(matching query: SearchQuery, page: Int) async throws -> SongPage {
        let cacheKey = SongSearchCacheKey(query: query, page: page)

        if let cachedPage = await cache.page(forKey: cacheKey) {
            return cachedPage
        }

        let fetchedPage = try await fetchPage(term: query.term, page: page)
        await cache.setPage(fetchedPage, forKey: cacheKey)
        return fetchedPage
    }

    private func fetchPage(term: String, page: Int) async throws -> SongPage {
        do {
            return try await remoteDataSource.searchSongs(term: term, page: page)
        } catch let error as CancellationError {
            throw error
        } catch let error as URLError where Self.connectivityErrorCodes.contains(error.code) {
            throw SongSearchError.connectivity
        } catch is URLError, is HTTPError {
            throw SongSearchError.serviceUnavailable
        } catch {
            throw SongSearchError.invalidResponse
        }
    }

    /// Errors the user can fix by checking their connection. Any other `URLError`
    /// (TLS, unexpected response…) is a problem on the service's side.
    private static let connectivityErrorCodes: Set<URLError.Code> = [
        .notConnectedToInternet,
        .networkConnectionLost,
        .timedOut,
        .cannotFindHost,
        .cannotConnectToHost,
        .dnsLookupFailed,
        .dataNotAllowed,
        .internationalRoamingOff,
        .callIsActive
    ]
}
