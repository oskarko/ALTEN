import SearchDomain
import SwiftUI

struct SongDetailView: View {
    private let viewData: SongDetailViewData

    init(song: Song) {
        viewData = SongDetailViewData(song: song)
    }

    var body: some View {
        List {
            Section {
                header
                    .listRowBackground(Color.clear)
                    .listRowInsets(EdgeInsets())
            }

            Section {
                ForEach(viewData.fields) { field in
                    LabeledContent {
                        Text(field.value)
                    } label: {
                        Text(field.kind.label)
                    }
                }
            } header: {
                Text(Strings.Detail.section)
            }

            if let storeURL = viewData.storeURL {
                Section {
                    Link(destination: storeURL) {
                        Label {
                            Text(Strings.Detail.openInAppleMusic)
                        } icon: {
                            Image(systemName: "arrow.up.forward.app")
                        }
                    }
                }
            }
        }
        .navigationTitle(viewData.title)
        .navigationBarTitleDisplayMode(.inline)
    }

    private var header: some View {
        VStack(spacing: 12) {
            ArtworkImage(url: viewData.artworkURL)
                .aspectRatio(1, contentMode: .fit)
                .frame(maxWidth: 260)
                .clipShape(.rect(cornerRadius: 12))
                .shadow(radius: 8, y: 4)

            VStack(spacing: 4) {
                Text(viewData.title)
                    .font(.title2.bold())
                Text(viewData.artistName)
                    .font(.title3)
                    .foregroundStyle(.secondary)
            }
            .multilineTextAlignment(.center)
            .accessibilityElement(children: .combine)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical)
    }
}

#if DEBUG
#Preview {
    NavigationStack {
        SongDetailView(song: Song.previewSamples[0])
    }
}
#endif
