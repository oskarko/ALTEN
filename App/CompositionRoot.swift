import SearchData
import SearchDomain
import SearchPresentation

/// The only place that knows about concrete implementations of every layer.
enum CompositionRoot {
    static let searchCacheTimeToLive: Duration = .seconds(5 * 60)

    static func makeSearchViewModel() -> SearchViewModel {
        let repository = DefaultSongRepository(
            remoteDataSource: ITunesSongRemoteDataSource(httpClient: URLSessionHTTPClient()),
            cache: InMemoryExpiringCache<SongSearchCacheKey, SongPage>(timeToLive: searchCacheTimeToLive)
        )
        let searchSongs = DefaultSearchSongsUseCase(repository: repository)
        return SearchViewModel(searchSongs: searchSongs)
    }
}
