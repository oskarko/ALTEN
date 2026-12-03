public import Foundation

public struct Song: Identifiable, Hashable, Sendable {
    public let id: Int
    public let title: String
    public let artistName: String
    public let albumName: String?
    public let genre: String?
    public let releaseDate: Date?
    public let duration: Duration?
    public let price: Price?
    public let artwork: Artwork?
    public let storeURL: URL?

    public init(
        id: Int,
        title: String,
        artistName: String,
        albumName: String? = nil,
        genre: String? = nil,
        releaseDate: Date? = nil,
        duration: Duration? = nil,
        price: Price? = nil,
        artwork: Artwork? = nil,
        storeURL: URL? = nil
    ) {
        self.id = id
        self.title = title
        self.artistName = artistName
        self.albumName = albumName
        self.genre = genre
        self.releaseDate = releaseDate
        self.duration = duration
        self.price = price
        self.artwork = artwork
        self.storeURL = storeURL
    }
}

public struct Price: Hashable, Sendable {
    public let amount: Decimal
    public let currencyCode: String

    public init(amount: Decimal, currencyCode: String) {
        self.amount = amount
        self.currencyCode = currencyCode
    }
}

public struct Artwork: Hashable, Sendable {
    public let thumbnailURL: URL
    public let largeURL: URL

    public init(thumbnailURL: URL, largeURL: URL) {
        self.thumbnailURL = thumbnailURL
        self.largeURL = largeURL
    }
}
