import SearchPresentation
import SwiftUI

@main
struct ALTENApp: App {
    @State private var searchViewModel = CompositionRoot.makeSearchViewModel()

    var body: some Scene {
        WindowGroup {
            SearchView(viewModel: searchViewModel)
        }
    }
}
