import SearchDomain
import Testing

@Suite("SearchQuery")
struct SearchQueryTests {
    @Test(arguments: ["", " ", "   ", "\n\t "])
    func `Blank input does not produce a query`(rawValue: String) {
        #expect(SearchQuery(rawValue) == nil)
    }

    @Test(
        arguments: [
            ("daft punk", "daft punk"),
            ("  daft punk  ", "daft punk"),
            ("daft    punk", "daft punk"),
            ("\tdaft\npunk ", "daft punk")
        ]
    )
    func `Whitespace is trimmed and collapsed`(rawValue: String, expectedTerm: String) {
        #expect(SearchQuery(rawValue)?.term == expectedTerm)
    }

    @Test
    func `Equivalent inputs produce equal queries`() {
        #expect(SearchQuery(" queen ") == SearchQuery("queen"))
    }
}
