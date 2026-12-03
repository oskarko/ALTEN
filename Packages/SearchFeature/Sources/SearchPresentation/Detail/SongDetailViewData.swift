import Foundation
import SearchDomain

/// Ready-to-display content for the detail screen. Formatting lives here, away
/// from the view, so it can be unit tested with a fixed locale.
struct SongDetailViewData: Equatable {
    struct Field: Identifiable, Equatable {
        let label: String
        let value: String

        var id: String { label }
    }

    let title: String
    let artistName: String
    let artworkURL: URL?
    let storeURL: URL?
    let fields: [Field]

    init(song: Song, locale: Locale = .autoupdatingCurrent) {
        title = song.title
        artistName = song.artistName
        artworkURL = song.artwork?.largeURL
        storeURL = song.storeURL

        let candidates: [(String, String?)] = [
            ("Album", song.albumName),
            ("Genre", song.genre),
            ("Released", song.releaseDate.map { Self.formatReleaseDate($0, locale: locale) }),
            ("Duration", song.duration.map { Self.formatDuration($0, locale: locale) }),
            ("Price", song.price.map { $0.amount.formatted(.currency(code: $0.currencyCode).locale(locale)) })
        ]
        fields = candidates.compactMap { label, value in
            value.map { Field(label: label, value: $0) }
        }
    }

    /// Truncated rather than rounded, as music players do (5:54.9 is shown as 5:54).
    private static func formatDuration(_ duration: Duration, locale: Locale) -> String {
        let pattern = Duration.TimeFormatStyle.Pattern.minuteSecond(padMinuteToLength: 1, roundFractionalSeconds: .towardZero)
        return duration.formatted(.time(pattern: pattern).locale(locale))
    }

    /// Release dates are calendar days expressed in UTC, so they are formatted in
    /// UTC as well; otherwise they could show the previous day in the Americas.
    private static func formatReleaseDate(_ date: Date, locale: Locale) -> String {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        let style = Date.FormatStyle(date: .long, time: .omitted, locale: locale, calendar: calendar, timeZone: .gmt)
        return date.formatted(style)
    }
}
