import Foundation
public import Observation
public import SearchDomain

/// Main actor isolated, like the whole module (see `defaultIsolation` in Package.swift).
@Observable
public final class SearchViewModel {
    public enum State: Equatable {
        case idle
        case loading
        case loaded([Song])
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

    /// Only one search is alive at a time: starting a new one cancels the previous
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

                let songs = try await searchSongs.execute(term: searchQuery.term)

                // A cancelled task may still get a response (e.g. from cache or a
                // request that finished just in time); it must never reach the UI.
                try Task.checkCancellation()
                self?.state = songs.isEmpty ? .empty(term: searchQuery.term) : .loaded(songs)
            } catch is CancellationError {
                // Superseded by a newer search: nothing to show.
            } catch {
                guard !Task.isCancelled else { return }
                self?.state = .failed(message: Self.message(for: error))
            }
        }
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
