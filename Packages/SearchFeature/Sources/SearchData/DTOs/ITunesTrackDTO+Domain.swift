import Foundation
import SearchDomain

extension ITunesTrackDTO {
    /// Returns `nil` for items that lack the minimum data to be shown.
    func toDomain() -> Song? {
        guard let trackId, let trackName, let artistName else { return nil }

        return Song(
            id: trackId,
            title: trackName,
            artistName: artistName,
            albumName: collectionName,
            genre: primaryGenreName,
            releaseDate: releaseDate.flatMap { try? Date($0, strategy: .iso8601) },
            duration: trackTimeMillis.map { .milliseconds($0) },
            price: makePrice(),
            artwork: artworkUrl100.map(Self.makeArtwork),
            storeURL: trackViewUrl
        )
    }

    private func makePrice() -> Price? {
        // The API uses negative prices for tracks that cannot be bought on their own.
        guard let trackPrice, trackPrice >= 0, let currency else { return nil }
        return Price(amount: trackPrice, currencyCode: currency)
    }

    /// Artwork URLs encode their size in the last path component ("100x100bb.jpg"),
    /// so a bigger version can be requested by rewriting it.
    private static func makeArtwork(from thumbnailURL: URL) -> Artwork {
        let largeFileName = thumbnailURL.lastPathComponent.replacingOccurrences(of: "100x100", with: "600x600")
        return Artwork(
            thumbnailURL: thumbnailURL,
            largeURL: thumbnailURL.deletingLastPathComponent().appending(path: largeFileName)
        )
    }
}
