import Foundation
@testable import SearchPresentation
import SearchDomain
import Testing

@Suite("SongDetailViewData", .tags(.formatting))
struct SongDetailViewDataTests {
    private let locale = Locale(identifier: "en_US")

    @Test
    func `Formats every available field`() throws {
        let song = Song(
            id: 1,
            title: "Bohemian Rhapsody",
            artistName: "Queen",
            albumName: "A Night at the Opera",
            genre: "Rock",
            releaseDate: Date(timeIntervalSince1970: 183_988_800),
            duration: .milliseconds(354_947),
            price: Price(amount: Decimal(string: "1.29")!, currencyCode: "EUR"),
            artwork: Artwork(
                thumbnailURL: URL(string: "https://example.com/100x100bb.jpg")!,
                largeURL: URL(string: "https://example.com/600x600bb.jpg")!
            ),
            storeURL: URL(string: "https://music.apple.com/song")
        )

        let sut = SongDetailViewData(song: song, locale: locale)

        #expect(sut.title == "Bohemian Rhapsody")
        #expect(sut.artistName == "Queen")
        #expect(sut.artworkURL?.lastPathComponent == "600x600bb.jpg")
        #expect(sut.storeURL == URL(string: "https://music.apple.com/song"))
        #expect(sut.fields == [
            .init(label: "Album", value: "A Night at the Opera"),
            .init(label: "Genre", value: "Rock"),
            .init(label: "Released", value: "October 31, 1975"),
            .init(label: "Duration", value: "5:54"),
            .init(label: "Price", value: "€1.29")
        ])
    }

    @Test
    func `Leaves out the fields the song does not have`() {
        let song = Song(id: 1, title: "Demo", artistName: "Band", genre: "Pop")

        let sut = SongDetailViewData(song: song, locale: locale)

        #expect(sut.fields == [.init(label: "Genre", value: "Pop")])
        #expect(sut.artworkURL == nil)
        #expect(sut.storeURL == nil)
    }
}
