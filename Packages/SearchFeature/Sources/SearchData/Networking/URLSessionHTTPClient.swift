public import Foundation

public struct URLSessionHTTPClient: HTTPClient {
    private let session: URLSession

    public init(session: URLSession = .uncached) {
        self.session = session
    }

    public func data(for request: URLRequest) async throws -> (Data, HTTPURLResponse) {
        do {
            let (data, response) = try await session.data(for: request)
            guard let httpResponse = response as? HTTPURLResponse else {
                throw URLError(.badServerResponse)
            }
            return (data, httpResponse)
        } catch let error as URLError where error.code == .cancelled && Task.isCancelled {
            // URLSession reports task cancellation as a URLError. Upper layers only
            // need to know about Swift's structured cancellation. A request cancelled
            // by the system while the task is still alive stays a URLError, so it is
            // reported as a failure instead of being silently ignored.
            throw CancellationError()
        }
    }
}

extension URLSession {
    /// Search results are cached by the repository with its own expiration policy,
    /// so HTTP caching is disabled to keep a single source of truth.
    public static let uncached: URLSession = {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.requestCachePolicy = .reloadIgnoringLocalCacheData
        configuration.urlCache = nil
        configuration.timeoutIntervalForRequest = 15
        return URLSession(configuration: configuration)
    }()
}
