import Foundation

/// User-facing text of the feature. Translations live in `Localizable.xcstrings`,
/// which is in this module's bundle rather than the app's, so every resource
/// points at `Bundle.module` explicitly.
nonisolated enum Strings {
    enum Search {
        static let title = resource("search.title", default: "Music Search")
        static let prompt = resource("search.prompt", default: "Songs, artists or albums")
        static let idleTitle = resource("search.idle.title", default: "Search for music")
        static let idleMessage = resource("search.idle.message", default: "Type the name of a song, an artist or an album.")
        static let failureTitle = resource("search.failure.title", default: "Search failed")
        static let connectivityFailure = resource(
            "search.failure.connectivity",
            default: "Check your internet connection and try again."
        )
        static let serviceUnavailableFailure = resource(
            "search.failure.serviceUnavailable",
            default: "The music service is not available right now. Please try again later."
        )
        static let unknownFailure = resource("search.failure.unknown", default: "Something went wrong. Please try again.")
        static let retry = resource("search.retry", default: "Try Again")
        static let loadingNextPage = resource("search.nextPage.loading", default: "Loading more results")
        static let nextPageFailure = resource("search.nextPage.failure", default: "Couldn't load more results.")
    }

    enum Detail {
        static let section = resource("detail.section", default: "Details")
        static let album = resource("detail.album", default: "Album")
        static let genre = resource("detail.genre", default: "Genre")
        static let released = resource("detail.released", default: "Released")
        static let duration = resource("detail.duration", default: "Duration")
        static let price = resource("detail.price", default: "Price")
        static let openInAppleMusic = resource("detail.openInAppleMusic", default: "Open in Apple Music")
    }

    /// The default value is a plain `String` on purpose: a `String.LocalizationValue`
    /// parameter would make Xcode extract every English text as a key of its own,
    /// next to the semantic keys the catalog is written with.
    private static func resource(_ key: StaticString, default defaultValue: String) -> LocalizedStringResource {
        LocalizedStringResource(
            key,
            defaultValue: String.LocalizationValue(defaultValue),
            bundle: .atURL(Bundle.module.bundleURL)
        )
    }
}
