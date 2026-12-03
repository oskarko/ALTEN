import Foundation

struct ITunesSearchResponseDTO: Decodable {
    let results: [ITunesTrackDTO]
}

/// Every field is optional on purpose: the API is loosely typed and a single
/// incomplete item must not make the whole response fail to decode.
struct ITunesTrackDTO: Decodable {
    let trackId: Int?
    let trackName: String?
    let artistName: String?
    let collectionName: String?
    let primaryGenreName: String?
    let releaseDate: String?
    let trackTimeMillis: Int?
    let trackPrice: Decimal?
    let currency: String?
    let artworkUrl100: URL?
    let trackViewUrl: URL?
}
