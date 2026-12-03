public import Foundation

/// iTunes Search API: https://performance-partners.apple.com/search-api
public struct ITunesSearchEndpoint: Sendable {
    /// The API never returns more than 200 results for a search.
    public static let maximumResultCount = 200

    public let baseURL: URL
    public let countryCode: String
    public let pageSize: Int

    public init(
        baseURL: URL = URL(string: "https://itunes.apple.com")!,
        countryCode: String = "ES",
        pageSize: Int = 50
    ) {
        precondition(pageSize > 0, "The page size must be positive")
        self.baseURL = baseURL
        self.countryCode = countryCode
        self.pageSize = pageSize
    }

    func searchSongsRequest(term: String, limit: Int) -> URLRequest {
        let url = baseURL
            .appending(path: "search")
            .appending(queryItems: [
                URLQueryItem(name: "term", value: term),
                URLQueryItem(name: "media", value: "music"),
                URLQueryItem(name: "entity", value: "song"),
                URLQueryItem(name: "country", value: countryCode),
                URLQueryItem(name: "limit", value: String(limit))
            ])
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        return request
    }
}
