public import Foundation

public protocol HTTPClient: Sendable {
    /// Implementations must throw `CancellationError` when the calling task is cancelled.
    func data(for request: URLRequest) async throws -> (Data, HTTPURLResponse)
}

enum HTTPError: Error, Equatable {
    case unacceptableStatusCode(Int)
}
