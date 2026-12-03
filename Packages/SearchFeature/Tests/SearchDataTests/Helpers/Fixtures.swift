import Foundation
import SearchDomain
import Testing

enum Fixtures {
    static func searchSongsResponse() throws -> Data {
        let url = try #require(Bundle.module.url(forResource: "search_songs_response", withExtension: "json"))
        return try Data(contentsOf: url)
    }

    /// A response with `count` minimal but complete songs, with ids starting at 1.
    static func searchSongsResponse(count: Int) -> Data {
        let items = (1...count).map { id in
            #"{"trackId": \#(id), "trackName": "Song \#(id)", "artistName": "Artist"}"#
        }
        return Data(#"{"resultCount": \#(count), "results": [\#(items.joined(separator: ","))]}"#.utf8)
    }
}

extension Song {
    static func stub(id: Int = 1, title: String = "Song") -> Song {
        Song(id: id, title: title, artistName: "Artist")
    }
}

extension SongPage {
    static func stub(ids: Int..., hasMore: Bool = false) -> SongPage {
        SongPage(songs: ids.map { Song.stub(id: $0) }, hasMore: hasMore)
    }
}
