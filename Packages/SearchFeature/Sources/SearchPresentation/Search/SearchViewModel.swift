import Foundation
public import Observation
public import SearchDomain

/// Main actor isolated, like the whole module (see `defaultIsolation` in Package.swift).
@Observable
public final class SearchViewModel {
    public enum State: Equatable {
        case idle
        case loading
        case loaded(SearchResults)
        case empty(term: String)
        case failed(message: String)
    }

    public var query = "" {
        didSet {
            guard query != oldValue else { return }
            startSearch(debounced: true)
        }
    }

    public private(set) var state: State = .idle

    @ObservationIgnored private let searchSongs: any SearchSongsUseCase
    @ObservationIgnored private let debounceInterval: Duration
    /// The search or next page request in flight, if any.
    @ObservationIgnored private(set) var searchTask: Task<Void, Never>?

    public init(searchSongs: any SearchSongsUseCase, debounceInterval: Duration = .milliseconds(300)) {
        self.searchSongs = searchSongs
        self.debounceInterval = debounceInterval
    }

    isolated deinit {
        searchTask?.cancel()
    }

    /// Runs the current query right away, skipping the debounce (e.g. return key).
    public func submit() {
        startSearch(debounced: false)
    }

    public func retry() {
        startSearch(debounced: false)
    }

    /// Appends the next page of the current results. Safe to call repeatedly:
    /// it does nothing while a page is loading or once every page is shown.
    public func loadNextPage() {
        guard case .loaded(var results) = state, results.pagination.canRequestNextPage else { return }

        results.pagination = .loading
        state = .loaded(results)

        let term = results.term
        let page = results.nextPage
        // Shares the task slot with searches, so a new search also cancels this request.
        searchTask = Task(name: "Song search, page \(page)") { [weak self, searchSongs] in
            do {
                let songPage = try await searchSongs.execute(term: term, page: page)
                try Task.checkCancellation()
                self?.append(songPage, term: term)
            } catch is CancellationError {
                // Superseded by a newer search: nothing to show.
            } catch {
                guard !Task.isCancelled else { return }
                self?.setPagination(.failed, term: term)
            }
        }
    }

    /// Only one request is alive at a time: starting a new search cancels the previous
    /// task, which also cancels its network request.
    private func startSearch(debounced: Bool) {
        searchTask?.cancel()
        searchTask = nil

        guard let searchQuery = SearchQuery(query) else {
            state = .idle
            return
        }

        // Results of the previous query are cleared straight away.
        state = .loading

        let delay = debounced ? debounceInterval : .zero
        searchTask = Task(name: "Song search") { [weak self, searchSongs] in
            do {
                if delay > .zero {
                    try await Task.sleep(for: delay)
                }
                try Task.checkCancellation()

                let songPage = try await searchSongs.execute(term: searchQuery.term, page: 0)

                // A cancelled task may still get a response (e.g. from cache or a
                // request that finished just in time); it must never reach the UI.
                try Task.checkCancellation()
                self?.state = songPage.songs.isEmpty
                    ? .empty(term: searchQuery.term)
                    : .loaded(SearchResults(term: searchQuery.term, firstPage: songPage))
            } catch is CancellationError {
                // Superseded by a newer search: nothing to show.
            } catch {
                guard !Task.isCancelled else { return }
                self?.state = .failed(message: Self.message(for: error))
            }
        }
    }

    private func append(_ songPage: SongPage, term: String) {
        guard case .loaded(var results) = state, results.term == term else { return }
        results.append(songPage)
        state = .loaded(results)
    }

    private func setPagination(_ pagination: SearchResults.Pagination, term: String) {
        guard case .loaded(var results) = state, results.term == term else { return }
        results.pagination = pagination
        state = .loaded(results)
    }

    private static func message(for error: any Error) -> String {
        switch error as? SongSearchError {
        case .connectivity:
            "Check your internet connection and try again."
        case .serviceUnavailable:
            "The music service is not available right now. Please try again later."
        case .invalidResponse, nil:
            "Something went wrong. Please try again."
        }
    }
}
