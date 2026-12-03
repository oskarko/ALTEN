import SwiftUI

/// Last row of the results list. It asks for the next page as soon as it scrolls
/// into view, and offers a retry if that request failed.
struct PaginationFooter: View {
    let pagination: SearchResults.Pagination
    let loadNextPage: () -> Void

    var body: some View {
        switch pagination {
        case .available:
            // A separate branch from `.loading`, so it appears again (and loads
            // again) if a page brings nothing new.
            spinner.onAppear(perform: loadNextPage)
        case .loading:
            spinner
        case .failed:
            VStack(spacing: 8) {
                Text(Strings.Search.nextPageFailure)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                Button(action: loadNextPage) {
                    Text(Strings.Search.retry)
                }
                    .buttonStyle(.bordered)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 8)
            .listRowSeparator(.hidden)
        case .complete:
            EmptyView()
        }
    }

    private var spinner: some View {
        ProgressView()
            .accessibilityLabel(Text(Strings.Search.loadingNextPage))
            .frame(maxWidth: .infinity)
            .padding(.vertical, 8)
            .listRowSeparator(.hidden)
    }
}
