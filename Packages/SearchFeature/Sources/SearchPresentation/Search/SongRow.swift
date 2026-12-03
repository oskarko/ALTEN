import SearchDomain
import SwiftUI

struct SongRow: View {
    let song: Song

    var body: some View {
        HStack(spacing: 12) {
            ArtworkImage(url: song.artwork?.thumbnailURL)
                .frame(width: 56, height: 56)
                .clipShape(.rect(cornerRadius: 8))

            VStack(alignment: .leading, spacing: 2) {
                Text(song.title)
                    .font(.headline)
                Text(song.artistName)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                if let albumName = song.albumName {
                    Text(albumName)
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                }
            }
            .lineLimit(1)
        }
        .padding(.vertical, 4)
        .accessibilityElement(children: .combine)
    }
}

#if DEBUG
#Preview {
    List(Song.previewSamples) { SongRow(song: $0) }
}
#endif
