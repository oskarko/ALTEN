public import SearchDomain

/// The songs found for a term so far, and whether more can be loaded.
public struct SearchResults: Equatable, Sendable {
    public enum Pagination: Equatable, Sendable {
        case available
        case loading
        case failed
        case complete

        var canRequestNextPage: Bool {
            self == .available || self == .failed
        }
    }

    public let term: String
    public private(set) var songs: [Song]
    public internal(set) var pagination: Pagination
    private(set) var nextPage: Int

    init(term: String, firstPage: SongPage) {
        self.term = term
        songs = []
        pagination = .available
        nextPage = 0
        append(firstPage)
    }

    /// Songs already shown are skipped, so the list never has two rows with the same id.
    mutating func append(_ page: SongPage) {
        var knownIDs = Set(songs.map(\.id))
        songs += page.songs.filter { knownIDs.insert($0.id).inserted }
        pagination = page.hasMore ? .available : .complete
        nextPage += 1
    }
}
