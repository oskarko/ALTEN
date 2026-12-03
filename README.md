# ALTEN – Prueba técnica iOS

App de iOS en SwiftUI que busca canciones en la **iTunes Search API** y muestra el detalle de cada resultado. Está construida sobre Clean Architecture (Data / Domain / Presentation), con Swift Concurrency, cancelación de búsquedas y caché en memoria con caducidad.

## API elegida

[iTunes Search API](https://performance-partners.apple.com/search-api) de Apple:

```
GET https://itunes.apple.com/search?term={texto}&media=music&entity=song&country=ES&limit=50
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

- **SearchDomain**: entidades (`Song`, `SearchQuery`), el contrato `SongRepository`, el caso de uso `SearchSongsUseCase` y los errores de negocio. Es Swift puro, sin dependencias de UI ni de red.
- **SearchData**: cliente HTTP (`URLSessionHTTPClient`), endpoint, DTOs y su mapeo a dominio, `ITunesSongRemoteDataSource`, la caché `InMemoryExpiringCache` y `DefaultSongRepository`, que lo une todo y traduce los errores técnicos a errores de dominio.
- **SearchPresentation**: `SearchViewModel` (`@Observable`), las vistas SwiftUI y `SongDetailViewData`, que deja preparado y formateado lo que muestra el detalle. Solo conoce Domain.
- **App**: únicamente `CompositionRoot`, el único sitio donde se instancian las implementaciones concretas.

`SearchQuery` es un value object que garantiza que el término no está vacío, sin espacios al principio ni al final y con los espacios internos colapsados. Así `"  daft   punk "` y `"daft punk"` son la misma búsqueda, tanto para la red como para la caché.

## Concurrencia y cancelación

- Solo hay una búsqueda viva a la vez. Cada cambio en el texto cancela la `Task` anterior antes de crear la nueva.
- La cancelación se propaga de forma estructurada hasta `URLSession`, así que la petición HTTP en curso también se cancela. `URLSessionHTTPClient` convierte `URLError.cancelled` en `CancellationError` para que las capas superiores solo traten con la cancelación de Swift.
- Al empezar una búsqueda, los resultados anteriores se sustituyen inmediatamente por el estado de carga.
- Después de cada `await` se vuelve a comprobar `Task.checkCancellation()`. Si una respuesta llega cuando su tarea ya se ha cancelado (por ejemplo, desde caché o porque la petición terminó justo a tiempo), se descarta y nunca llega a la UI.
- Hay un debounce de 300 ms para no lanzar una petición por cada tecla. Pulsar *buscar* en el teclado ejecuta la búsqueda sin esperar.
- `isolated deinit` cancela la búsqueda pendiente si el ViewModel se libera.

El proyecto usa Swift 6 con concurrencia estricta y, además, las funciones que serán el comportamiento por defecto en Swift 7 (`NonisolatedNonsendingByDefault`, `InferIsolatedConformances`, `ExistentialAny`, `InternalImportsByDefault`, `MemberImportVisibility`). Presentation y App tienen aislamiento por defecto en `MainActor`. Domain y Data no están aisladas, y la decodificación del JSON se marca como `@concurrent` para que no ocupe el hilo principal.

## Caché

- Es un `actor` genérico, `InMemoryExpiringCache<Key, Value>`, así que es seguro desde cualquier hilo. Cada entrada tiene un TTL de **5 minutos**, configurable en `CompositionRoot`.
- El repositorio sigue el patrón *cache-aside*: si hay un resultado válido para la query, lo devuelve sin llamar a la red. Si no lo hay o ha caducado, lo pide a la red, actualiza la caché y lo devuelve.
- La clave es el término normalizado en minúsculas, porque la API no distingue mayúsculas: `Queen` y `queen` comparten entrada.
- Los resultados vacíos también se guardan. Los errores no, para que reintentar vaya a la red.
- La caducidad se mide con `ContinuousClock`, que es monótono: cambiar la hora del dispositivo no alarga ni acorta la vida de una entrada. El reloj se inyecta, y gracias a eso los tests de caducidad son deterministas y no esperan tiempo real.
- Las entradas caducadas se eliminan al leerlas y en cada escritura, así que la memoria no crece sin límite.
- La caché HTTP de `URLSession` está desactivada para que haya una sola fuente de verdad.
- Está detrás del protocolo `SongSearchCache`, de modo que añadir persistencia en disco no obligaría a tocar el repositorio.

## Tests

Usan **Swift Testing**: tests parametrizados, nombres con raw identifiers, tags (`.cache`, `.cancellation`, `.networking`, `.errorHandling`, `.formatting`) y `timeLimit` en las suites que mantienen tareas suspendidas.

| Módulo | Qué se cubre |
| --- | --- |
| `SearchDomainTests` | Normalización de `SearchQuery`. El caso de uso con un repositorio mock: delega la query normalizada, no llama al repositorio con texto vacío y propaga errores y cancelación. |
| `SearchDataTests` | Caché: valor válido, caducidad, sobrescritura, claves independientes y limpieza. Repositorio: sirve desde caché sin llamar a la red, vuelve a la red al caducar y actualiza la caché, no cachea errores, mapea errores y propaga la cancelación. Data source: construcción de la request, decodificación de un JSON real, items incompletos y códigos HTTP de error. |
| `SearchPresentationTests` | Estados del ViewModel, debounce y **cancelación**: con un doble que retiene una búsqueda en vuelo, se comprueba que una búsqueda nueva cancela la anterior y que, aunque la respuesta antigua llegue después, nunca se muestra. También el formato del detalle con locale fijo. |

Los tests de cancelación no usan esperas por tiempo: el doble expone un `AsyncStream` que avisa cuando la búsqueda ha empezado, y el test decide cuándo liberarla. Así son deterministas.

## Posibles mejoras

- Unificar peticiones concurrentes idénticas en una sola (*request coalescing*).
- Persistir la caché en disco y limitar su número de entradas (LRU).
- Paginación de resultados.
- Localización de los textos de la UI con String Catalogs.
- Tests de UI con un caso de uso stub inyectado por argumento de lanzamiento.
