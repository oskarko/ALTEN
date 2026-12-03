public enum SongSearchError: Error, Equatable, Sendable {
    /// The device could not reach the service (offline, timeout, DNS...).
    case connectivity
    /// The service answered with an error status code.
    case serviceUnavailable
    /// The service answered with something we could not understand.
    case invalidResponse
}
