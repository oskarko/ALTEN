import Foundation
import SearchData

actor HTTPClientSpy: HTTPClient {
    private let result: Result<(Data, HTTPURLResponse), any Error>
    private(set) var requests: [URLRequest] = []

    init(result: Result<(Data, HTTPURLResponse), any Error>) {
        self.result = result
    }

    init(statusCode: Int, data: Data) {
        let response = HTTPURLResponse(
            url: URL(string: "https://example.com")!,
            statusCode: statusCode,
            httpVersion: nil,
            headerFields: nil
        )!
        self.init(result: .success((data, response)))
    }

    func data(for request: URLRequest) async throws -> (Data, HTTPURLResponse) {
        requests.append(request)
        return try result.get()
    }
}
