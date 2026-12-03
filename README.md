# ALTEN – Prueba técnica iOS

[![CI](https://github.com/oskarko/ALTEN/actions/workflows/ci.yml/badge.svg)](https://github.com/oskarko/ALTEN/actions/workflows/ci.yml)
![Swift 6.4](https://img.shields.io/badge/Swift-6.4-F05138?logo=swift&logoColor=white)
![iOS 18+](https://img.shields.io/badge/iOS-18%2B-000000?logo=apple&logoColor=white)
![SwiftUI](https://img.shields.io/badge/UI-SwiftUI-0A84FF)
![Swift Testing](https://img.shields.io/badge/tests-Swift%20Testing-34C759)

App de iOS en SwiftUI que busca canciones en la **iTunes Search API** y muestra el detalle de cada resultado. Está construida sobre Clean Architecture (Data / Domain / Presentation), con Swift Concurrency, cancelación de búsquedas, caché en memoria con caducidad, paginación con scroll infinito y la interfaz en inglés y español.

<p align="center">
  <img src="docs/screenshots/idle.png" width="250" alt="Pantalla de búsqueda vacía">
  <img src="docs/screenshots/list.png" width="250" alt="Resultados de la búsqueda">
  <img src="docs/screenshots/detail.png" width="250" alt="Detalle de una canción">
</p>

## API elegida

[iTunes Search API](https://performance-partners.apple.com/search-api) de Apple:

```
GET https://itunes.apple.com/search?term={texto}&media=music&entity=song&country=ES&limit={n}
```

La elegí porque es pública, no necesita API key y es estable. Además devuelve datos de sobra para un detalle con contenido: carátula, álbum, género, fecha de lanzamiento, duración y precio. Tiene un límite aproximado de 20 peticiones por minuto, y tanto el debounce como la caché ayudan a no llegar a él.

## Cómo ejecutarla

Requisitos: **Xcode 27** o posterior (Swift 6.4) e iOS 18 como mínimo.

1. Abrir `ALTEN.xcodeproj`.
2. Seleccionar el esquema `ALTEN` y un simulador de iPhone.
3. `⌘R` para ejecutar y `⌘U` para lanzar los tests.

Desde terminal:

```bash
xcodebuild test -project ALTEN.xcodeproj -scheme ALTEN \
  -destination 'platform=iOS Simulator,name=iPhone 17'
```

El proyecto se genera con [XcodeGen](https://github.com/yonaskolb/XcodeGen) a partir de `project.yml`. El `.xcodeproj` está versionado, así que no hace falta instalarlo para compilar.

## Arquitectura

Las capas son módulos de un Swift Package local (`Packages/SearchFeature`). Así las dependencias entre capas las comprueba el compilador y no dependen solo de la disciplina del equipo:

```
App (composition root)
 ├── SearchPresentation ──► SearchDomain
 └── SearchData ──────────► SearchDomain
```

- **SearchDomain**: entidades (`Song`, `SongPage`, `SearchQuery`), el contrato `SongRepository`, el caso de uso `SearchSongsUseCase` y los errores de negocio. Es Swift puro, sin dependencias de UI ni de red.
- **SearchData**: cliente HTTP (`URLSessionHTTPClient`), endpoint, DTOs y su mapeo a dominio, `ITunesSongRemoteDataSource`, la caché `InMemoryExpiringCache` y `DefaultSongRepository`, que lo une todo y traduce los errores técnicos a errores de dominio. Solo los errores de red que el usuario puede arreglar (sin conexión, timeout, host inalcanzable…) cuentan como problema de conexión; el resto (TLS, respuesta inesperada, códigos HTTP de error) es servicio no disponible. Cada campo del JSON se decodifica por separado, así que un valor con formato erróneo solo vacía ese campo y no tumba la búsqueda.
- **SearchPresentation**: `SearchViewModel` (`@Observable`), las vistas SwiftUI, `SongDetailViewData`, que deja preparado y formateado lo que muestra el detalle, y los textos localizados. Solo conoce Domain.
- **App**: únicamente `CompositionRoot`, el único sitio donde se instancian las implementaciones concretas.

`SearchQuery` es un value object que garantiza que el término no está vacío, sin espacios al principio ni al final y con los espacios internos colapsados. Así `"  daft   punk "` y `"daft punk"` son la misma búsqueda, tanto para la red como para la caché.

## Concurrencia y cancelación

- Solo hay una búsqueda viva a la vez. Cada cambio en el texto cancela la `Task` anterior antes de crear la nueva.
- La cancelación se propaga de forma estructurada hasta `URLSession`, así que la petición HTTP en curso también se cancela. `URLSessionHTTPClient` convierte `URLError.cancelled` en `CancellationError` para que las capas superiores solo traten con la cancelación de Swift, pero solo si la tarea está cancelada de verdad. Si el sistema cancela una petición por su cuenta, se muestra como error y la pantalla no se queda cargando para siempre.
- Al empezar una búsqueda, los resultados anteriores se sustituyen inmediatamente por el estado de carga.
- Después de cada `await` se vuelve a comprobar `Task.checkCancellation()`. Si una respuesta llega cuando su tarea ya se ha cancelado (por ejemplo, desde caché o porque la petición terminó justo a tiempo), se descarta y nunca llega a la UI.
- Hay un debounce de 300 ms para no lanzar una petición por cada tecla. Pulsar *buscar* en el teclado ejecuta la búsqueda sin esperar. Si el texto solo cambia en los espacios (`queen` → `queen `), la búsqueda normalizada es la misma y se mantienen los resultados y el scroll.
- `isolated deinit` cancela la búsqueda pendiente si el ViewModel se libera.

El proyecto usa Swift 6 con concurrencia estricta y, además, las funciones que serán el comportamiento por defecto en Swift 7 (`NonisolatedNonsendingByDefault`, `InferIsolatedConformances`, `ExistentialAny`, `InternalImportsByDefault`, `MemberImportVisibility`). Presentation y App tienen aislamiento por defecto en `MainActor`. Domain y Data no están aisladas, y la decodificación del JSON se marca como `@concurrent` para que no ocupe el hilo principal.

## Paginación

La iTunes Search API no admite `offset` (lo ignora), pero sí `limit`, hasta un máximo de 200 resultados, y el orden de los resultados es estable entre peticiones con distinto `limit`. Por eso cada página pide `limit = (página + 1) × 50` y se queda solo con el tramo nuevo:

| Página | `limit` | Resultados que se usan |
| --- | --- | --- |
| 0 | 50 | 1–50 |
| 1 | 100 | 51–100 |
| 3 | 200 | 151–200 |

- Hay más páginas si la API devuelve tantos resultados como se pidieron y aún no se ha llegado a 200. Las páginas posteriores al máximo devuelven una página vacía sin hacer ninguna petición.
- Este detalle vive solo en `ITunesSongRemoteDataSource`. Domain trabaja con `SongPage` (canciones + `hasMore`) y no sabe cómo pagina la API: si se cambiara por una con `offset`, solo cambiaría Data.
- La lista carga la siguiente página cuando aparece su pie (scroll infinito). Si falla, el pie muestra el error y un botón de reintentar, sin perder lo que ya se ha cargado.
- La carga de la siguiente página usa la misma `Task` que la búsqueda: una búsqueda nueva también cancela la página en curso, y una página que llega para un término que ya no es el actual se descarta.
- Si una página se queda vacía al descartar items incompletos pero la API indica que hay más, se sigue paginando en vez de mostrar «sin resultados».
- No se piden dos páginas a la vez, y las canciones repetidas entre páginas se descartan por id para que `List` no tenga identidades duplicadas.

## Caché

- Es un `actor` genérico, `InMemoryExpiringCache<Key, Value>`, así que es seguro desde cualquier hilo. Cada entrada tiene un TTL de **5 minutos**, configurable en `CompositionRoot`.
- El repositorio sigue el patrón *cache-aside*: si hay un resultado válido para la query y la página, lo devuelve sin llamar a la red. Si no lo hay o ha caducado, lo pide a la red, actualiza la caché y lo devuelve.
- La clave (`SongSearchCacheKey`) es el término normalizado en minúsculas más el número de página. La API no distingue mayúsculas, así que `Queen` y `queen` comparten entradas, y cada página caduca por su cuenta.
- Los resultados vacíos también se guardan. Los errores no, para que reintentar vaya a la red.
- Cada página caduca por su cuenta. Si una búsqueda se repite justo cuando la primera página ha caducado y la segunda no, las dos pueden venir de momentos distintos. Como el orden de la API es estable, en la práctica coinciden, y los ids duplicados se descartan igualmente. Caducar todas las páginas de un término a la vez lo evitaría del todo, a cambio de una caché más compleja; con un TTL de 5 minutos no compensa.
- La caducidad se mide con `ContinuousClock`, que es monótono: cambiar la hora del dispositivo no alarga ni acorta la vida de una entrada. El reloj se inyecta, y gracias a eso los tests de caducidad son deterministas y no esperan tiempo real.
- Las entradas caducadas se eliminan al leerlas y en cada escritura, así que la memoria no crece sin límite.
- La caché HTTP de `URLSession` está desactivada para que haya una sola fuente de verdad.
- Está detrás del protocolo `SongSearchCache`, de modo que añadir persistencia en disco no obligaría a tocar el repositorio.

## Localización

- La interfaz está en **inglés** (idioma de desarrollo) y **español**. Los textos están en un String Catalog (`Localizable.xcstrings`) dentro del módulo `SearchPresentation`, con claves semánticas (`search.idle.title`, `detail.album`…) y un comentario para el traductor en cada una.
- Al estar en un paquete, los textos se resuelven con `Bundle.module`. El enum `Strings` reúne todos los `LocalizedStringResource`, para que las vistas no repitan claves ni bundles y un error tipográfico en una clave no pase desapercibido.
- Los errores no llevan texto: el ViewModel expone `SearchFailure` (conectividad, servicio no disponible, desconocido) y la vista decide cómo contarlo. Así los tests comprueban el tipo de error, no frases.
- Fechas, duraciones y precios se formatean con el locale del usuario.
- La app declara ambos idiomas en `CFBundleLocalizations`, de modo que iOS elige el que prefiera el usuario. Para probar en español: *Edit Scheme › Run › Options › App Language*.

## Tests

Usan **Swift Testing**: tests parametrizados, nombres con raw identifiers, tags (`.cache`, `.cancellation`, `.pagination`, `.networking`, `.errorHandling`, `.formatting`, `.localization`) y `timeLimit` en las suites que mantienen tareas suspendidas.

| Módulo | Qué se cubre |
| --- | --- |
| `SearchDomainTests` | Normalización de `SearchQuery`. El caso de uso con un repositorio mock: delega la query normalizada y la página, no llama al repositorio con texto vacío y propaga errores y cancelación. |
| `SearchDataTests` | Caché: valor válido, caducidad, sobrescritura, claves independientes y limpieza. Repositorio: sirve desde caché sin llamar a la red, vuelve a la red al caducar y actualiza la caché, cachea cada página por separado, no cachea errores, mapea errores y propaga la cancelación. Data source: construcción de la request, `limit` y tramo de cada página, `hasMore` con respuestas completas, cortas y en el máximo de 200, páginas fuera de rango sin petición, decodificación de un JSON real, items incompletos, campos con formato erróneo que solo vacían ese campo, y códigos HTTP de error. |
| `SearchPresentationTests` | Estados del ViewModel, debounce de principio a fin, cambios solo de espacios y **cancelación**: con un doble que retiene una búsqueda en vuelo, se comprueba que una búsqueda nueva cancela la anterior y que, aunque la respuesta antigua llegue después, nunca se muestra. Paginación: siguiente página, última página, sin peticiones duplicadas, fallo con reintento, duplicados descartados y cancelación de la página en curso por una búsqueda nueva, y una primera página vacía tras filtrar que sigue paginando. Formato del detalle con locale fijo, y todos los textos en inglés y español. |

Los tests de cancelación no usan esperas por tiempo: el doble expone un `AsyncStream` que avisa cuando la búsqueda ha empezado, y el test decide cuándo liberarla. Así son deterministas.

## Posibles mejoras

- Unificar peticiones concurrentes idénticas en una sola (*request coalescing*).
- Persistir la caché en disco y limitar su número de entradas (LRU).
- Tests de UI con un caso de uso stub inyectado por argumento de lanzamiento.
