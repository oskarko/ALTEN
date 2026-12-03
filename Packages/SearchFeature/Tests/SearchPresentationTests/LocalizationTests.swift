import Foundation
@testable import SearchPresentation
import SearchDomain
import Testing

@Suite("Localization", .tags(.localization))
struct LocalizationTests {
    private static let english = Locale(identifier: "en")
    private static let spanish = Locale(identifier: "es")

    private func localized(_ resource: LocalizedStringResource, in locale: Locale) -> String {
        var resource = resource
        resource.locale = locale
        return String(localized: resource)
    }

    @Test(arguments: [
        (Strings.Search.title, "Music Search", "Buscar música"),
        (Strings.Search.prompt, "Songs, artists or albums", "Canciones, artistas o álbumes"),
        (Strings.Search.idleTitle, "Search for music", "Busca música"),
        (Strings.Search.idleMessage, "Type the name of a song, an artist or an album.", "Escribe el nombre de una canción, un artista o un álbum."),
        (Strings.Search.failureTitle, "Search failed", "No se ha podido buscar"),
        (Strings.Search.connectivityFailure, "Check your internet connection and try again.", "Comprueba tu conexión a internet y vuelve a intentarlo."),
        (
            Strings.Search.serviceUnavailableFailure,
            "The music service is not available right now. Please try again later.",
            "El servicio de música no está disponible ahora mismo. Inténtalo de nuevo más tarde."
        ),
        (Strings.Search.unknownFailure, "Something went wrong. Please try again.", "Algo ha ido mal. Vuelve a intentarlo."),
        (Strings.Search.retry, "Try Again", "Reintentar"),
        (Strings.Search.loadingNextPage, "Loading more results", "Cargando más resultados"),
        (Strings.Search.nextPageFailure, "Couldn't load more results.", "No se han podido cargar más resultados."),
        (Strings.Detail.section, "Details", "Detalles"),
        (Strings.Detail.album, "Album", "Álbum"),
        (Strings.Detail.genre, "Genre", "Género"),
        (Strings.Detail.released, "Released", "Lanzamiento"),
        (Strings.Detail.duration, "Duration", "Duración"),
        (Strings.Detail.price, "Price", "Precio"),
        (Strings.Detail.openInAppleMusic, "Open in Apple Music", "Abrir en Apple Music")
    ])
    func `Every text is translated from the string catalog`(resource: LocalizedStringResource, english: String, spanish: String) {
        #expect(localized(resource, in: Self.english) == english)
        #expect(localized(resource, in: Self.spanish) == spanish)
    }

    @Test
    func `Failure messages are localized`() {
        #expect(localized(SearchFailure.connectivity.message, in: Self.spanish) == "Comprueba tu conexión a internet y vuelve a intentarlo.")
        #expect(localized(SearchFailure.unknown.message, in: Self.spanish) == "Algo ha ido mal. Vuelve a intentarlo.")
    }

    @Test
    func `Detail labels are localized`() {
        let song = Song(id: 1, title: "Demo", artistName: "Band", albumName: "Album", genre: "Pop")

        let labels = SongDetailViewData(song: song, locale: Self.spanish).fields.map { localized($0.kind.label, in: Self.spanish) }

        #expect(labels == ["Álbum", "Género"])
    }
}
