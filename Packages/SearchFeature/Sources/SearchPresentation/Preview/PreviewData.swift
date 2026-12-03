#if DEBUG
import Foundation
import SearchDomain

nonisolated struct PreviewSearchSongsUseCase: SearchSongsUseCase {
    let result: Result<SongPage, any Error>

    func execute(term: String, page: Int) async throws -> SongPage {
        try result.get()
    }
}

extension Song {
    static let previewSamples: [Song] = [
        Song(
            id: 1,
            title: "Bohemian Rhapsody",
            artistName: "Queen",
            albumName: "A Night at the Opera",
            genre: "Rock",
            releaseDate: Date(timeIntervalSince1970: 183_988_800),
            duration: .seconds(354),
            price: Price(amount: 1.29, currencyCode: "EUR")
        ),
        Song(
            id: 2,
            title: "Get Lucky",
            artistName: "Daft Punk",
            albumName: "Random Access Memories",
            genre: "Dance",
            duration: .seconds(369)
        )
    ]
}
#endif
