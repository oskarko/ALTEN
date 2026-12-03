import Foundation
import SearchDomain
import Testing

enum Fixtures {
    static func searchSongsResponse() throws -> Data {
        let url = try #require(Bundle.module.url(forResource: "search_songs_response", withExtension: "json"))
        return try Data(contentsOf: url)
    }
}

extension Song {
    static func stub(id: Int = 1, title: String = "Song") -> Song {
        Song(id: id, title: title, artistName: "Artist")
    }
}
