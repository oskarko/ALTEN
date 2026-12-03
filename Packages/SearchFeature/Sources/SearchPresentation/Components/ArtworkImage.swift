import SwiftUI

struct ArtworkImage: View {
    let url: URL?

    var body: some View {
        AsyncImage(url: url) { phase in
            switch phase {
            case .success(let image):
                image
                    .resizable()
                    .scaledToFill()
            case .empty where url != nil:
                placeholder.overlay { ProgressView() }
            default:
                placeholder.overlay {
                    Image(systemName: "music.note")
                        .font(.title2)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .accessibilityHidden(true)
    }

    private var placeholder: some View {
        Rectangle().fill(.quaternary)
    }
}
