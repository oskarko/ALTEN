import SearchDomain
public import SwiftUI

public struct SearchView: View {
    @Bindable private var viewModel: SearchViewModel

    public init(viewModel: SearchViewModel) {
        self.viewModel = viewModel
    }

    public var body: some View {
        NavigationStack {
            content
                .navigationTitle("Music Search")
                .navigationDestination(for: Song.self) { song in
                    SongDetailView(song: song)
                }
                .searchable(
                    text: $viewModel.query,
                    placement: .navigationBarDrawer(displayMode: .always),
                    prompt: "Songs, artists or albums"
                )
                .onSubmit(of: .search) {
                    viewModel.submit()
                }
                .autocorrectionDisabled()
                .textInputAutocapitalization(.never)
        }
    }

    @ViewBuilder
    private var content: some View {
        switch viewModel.state {
        case .idle:
            ContentUnavailableView(
                "Search for music",
                systemImage: "music.note.list",
                description: Text("Type the name of a song, an artist or an album.")
            )
        case .loading:
            ProgressView()
                .controlSize(.large)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        case .empty(let term):
            ContentUnavailableView.search(text: term)
        case .failed(let message):
            ContentUnavailableView {
                Label("Search failed", systemImage: "exclamationmark.triangle")
            } description: {
                Text(message)
            } actions: {
                Button("Try Again") {
                    viewModel.retry()
                }
                .buttonStyle(.borderedProminent)
            }
        case .loaded(let songs):
            List(songs) { song in
                NavigationLink(value: song) {
                    SongRow(song: song)
                }
            }
            .listStyle(.plain)
        }
    }
}

#if DEBUG
#Preview("Results") {
    SearchView(viewModel: SearchViewModel(searchSongs: PreviewSearchSongsUseCase(result: .success(Song.previewSamples))))
}

#Preview("Error") {
    SearchView(viewModel: SearchViewModel(searchSongs: PreviewSearchSongsUseCase(result: .failure(SongSearchError.connectivity))))
}
#endif
