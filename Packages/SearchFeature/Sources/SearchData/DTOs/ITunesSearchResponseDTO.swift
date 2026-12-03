import Foundation

struct ITunesSearchResponseDTO: Decodable {
    let results: [ITunesTrackDTO]

    private enum CodingKeys: String, CodingKey {
        case results
    }

    init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        // An item that is not even an object is skipped instead of failing the page.
        results = try container.decode([Lenient<ITunesTrackDTO>].self, forKey: .results).compactMap(\.value)
    }
}

/// The API is loosely typed, so every field is decoded on its own: a missing or
/// malformed value (an empty URL, a number sent as text…) leaves only that field
/// empty, and a single bad item never makes the whole response fail to decode.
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

    private enum CodingKeys: String, CodingKey {
        case trackId, trackName, artistName, collectionName, primaryGenreName, releaseDate
        case trackTimeMillis, trackPrice, currency, artworkUrl100, trackViewUrl
    }

    init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        trackId = container.lenientValue(forKey: .trackId)
        trackName = container.lenientValue(forKey: .trackName)
        artistName = container.lenientValue(forKey: .artistName)
        collectionName = container.lenientValue(forKey: .collectionName)
        primaryGenreName = container.lenientValue(forKey: .primaryGenreName)
        releaseDate = container.lenientValue(forKey: .releaseDate)
        trackTimeMillis = container.lenientValue(forKey: .trackTimeMillis)
        trackPrice = container.lenientValue(forKey: .trackPrice)
        currency = container.lenientValue(forKey: .currency)
        artworkUrl100 = container.lenientURL(forKey: .artworkUrl100)
        trackViewUrl = container.lenientURL(forKey: .trackViewUrl)
    }
}

/// Wraps a value that may fail to decode without failing its container.
private struct Lenient<Value: Decodable>: Decodable {
    let value: Value?

    init(from decoder: any Decoder) throws {
        value = try? Value(from: decoder)
    }
}

private extension KeyedDecodingContainer {
    func lenientValue<Value: Decodable>(forKey key: Key) -> Value? {
        (try? decodeIfPresent(Value.self, forKey: key)) ?? nil
    }

    func lenientURL(forKey key: Key) -> URL? {
        guard let string: String = lenientValue(forKey: key), !string.isEmpty else { return nil }
        return URL(string: string)
    }
}
