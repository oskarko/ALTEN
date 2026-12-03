import Foundation
import SearchDomain

/// Ready-to-display content for the detail screen. Formatting lives here, away
/// from the view, so it can be unit tested with a fixed locale.
struct SongDetailViewData: Equatable {
    struct Field: Identifiable, Equatable {
        enum Kind: Equatable {
            case album, genre, releaseDate, duration, price
        }

        let kind: Kind
        let value: String

        var id: Kind { kind }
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

        let candidates: [(Field.Kind, String?)] = [
            (.album, song.albumName),
            (.genre, song.genre),
            (.releaseDate, song.releaseDate.map { Self.formatReleaseDate($0, locale: locale) }),
            (.duration, song.duration.map { Self.formatDuration($0, locale: locale) }),
            (.price, song.price.map { $0.amount.formatted(.currency(code: $0.currencyCode).locale(locale)) })
        ]
        fields = candidates.compactMap { kind, value in
            value.map { Field(kind: kind, value: $0) }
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

extension SongDetailViewData.Field.Kind {
    var label: LocalizedStringResource {
        switch self {
        case .album: Strings.Detail.album
        case .genre: Strings.Detail.genre
        case .releaseDate: Strings.Detail.released
        case .duration: Strings.Detail.duration
        case .price: Strings.Detail.price
        }
    }
}
