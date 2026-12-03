/// A search term that is guaranteed to be meaningful: never blank, trimmed and
/// with inner whitespace collapsed, so that "  daft   punk " and "daft punk"
/// are treated as the same search.
public struct SearchQuery: Hashable, Sendable {
    public let term: String

    public init?(_ rawValue: String) {
        let term = rawValue
            .split(whereSeparator: \.isWhitespace)
            .joined(separator: " ")
        guard !term.isEmpty else { return nil }
        self.term = term
    }
}
