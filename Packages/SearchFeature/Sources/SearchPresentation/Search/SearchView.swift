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
                .navigationTitle(Text(Strings.Search.title))
                .navigationDestination(for: Song.self) { song in
                    SongDetailView(song: song)
                }
                .searchable(
                    text: $viewModel.query,
                    placement: .navigationBarDrawer(displayMode: .always),
                    prompt: Text(Strings.Search.prompt)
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
            ContentUnavailableView {
                Label {
                    Text(Strings.Search.idleTitle)
                } icon: {
                    Image(systemName: "music.note.list")
                }
            } description: {
                Text(Strings.Search.idleMessage)
            }
        case .loading:
            ProgressView()
                .controlSize(.large)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        case .empty(let term):
            ContentUnavailableView.search(text: term)
        case .failed(let failure):
            ContentUnavailableView {
                Label {
                    Text(Strings.Search.failureTitle)
                } icon: {
                    Image(systemName: "exclamationmark.triangle")
                }
            } description: {
                Text(failure.message)
            } actions: {
                Button {
                    viewModel.retry()
                } label: {
                    Text(Strings.Search.retry)
                }
                .buttonStyle(.borderedProminent)
            }
        case .loaded(let results):
            List {
                ForEach(results.songs) { song in
                    NavigationLink(value: song) {
                        SongRow(song: song)
                    }
                }
                PaginationFooter(pagination: results.pagination) {
                    viewModel.loadNextPage()
                }
            }
            .listStyle(.plain)
        }
    }
}

#if DEBUG
#Preview("Results") {
    SearchView(viewModel: SearchViewModel(searchSongs: PreviewSearchSongsUseCase(result: .success(SongPage(songs: Song.previewSamples, hasMore: false)))))
}

#Preview("Error") {
    SearchView(viewModel: SearchViewModel(searchSongs: PreviewSearchSongsUseCase(result: .failure(SongSearchError.connectivity))))
}
#endif
