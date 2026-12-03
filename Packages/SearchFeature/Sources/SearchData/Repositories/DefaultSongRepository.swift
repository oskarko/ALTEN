import Foundation
public import SearchDomain

/// Cache-aside repository: a valid cached result is returned without touching the
/// network; otherwise the result is fetched, stored and returned.
public struct DefaultSongRepository: SongRepository {
    private let remoteDataSource: any SongRemoteDataSource
    private let cache: any SongSearchCache

    public init(remoteDataSource: any SongRemoteDataSource, cache: any SongSearchCache) {
        self.remoteDataSource = remoteDataSource
        self.cache = cache
    }

    public func searchSongs(matching query: SearchQuery) async throws -> [Song] {
        // The API is case insensitive, so "Queen" and "queen" share the same entry.
        let cacheKey = query.term.lowercased()

        if let cachedSongs = await cache.songs(forKey: cacheKey) {
            return cachedSongs
        }

        let songs = try await fetchSongs(term: query.term)
        await cache.setSongs(songs, forKey: cacheKey)
        return songs
    }

    private func fetchSongs(term: String) async throws -> [Song] {
        do {
            return try await remoteDataSource.searchSongs(term: term)
        } catch let error as CancellationError {
            throw error
        } catch is URLError {
            throw SongSearchError.connectivity
        } catch is HTTPError {
            throw SongSearchError.serviceUnavailable
        } catch {
            throw SongSearchError.invalidResponse
        }
    }
}
