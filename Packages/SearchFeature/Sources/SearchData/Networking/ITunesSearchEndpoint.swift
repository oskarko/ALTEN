public import Foundation

/// iTunes Search API: https://performance-partners.apple.com/search-api
public struct ITunesSearchEndpoint: Sendable {
    public let baseURL: URL
    public let countryCode: String
    public let resultLimit: Int

    public init(
        baseURL: URL = URL(string: "https://itunes.apple.com")!,
        countryCode: String = "ES",
        resultLimit: Int = 50
    ) {
        self.baseURL = baseURL
        self.countryCode = countryCode
        self.resultLimit = resultLimit
    }

    func searchSongsRequest(term: String) -> URLRequest {
        let url = baseURL
            .appending(path: "search")
            .appending(queryItems: [
                URLQueryItem(name: "term", value: term),
                URLQueryItem(name: "media", value: "music"),
                URLQueryItem(name: "entity", value: "song"),
                URLQueryItem(name: "country", value: countryCode),
                URLQueryItem(name: "limit", value: String(resultLimit))
            ])
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        return request
    }
}
