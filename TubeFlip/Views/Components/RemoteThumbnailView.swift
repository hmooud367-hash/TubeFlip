import SwiftUI

struct RemoteThumbnailView: View {
    let url: URL?
    var durationISO: String? = nil

    var body: some View {
        ZStack(alignment: .bottomTrailing) {
            Color.secondary.opacity(0.2)

            if let url {
                AsyncImage(url: url) { phase in
                    switch phase {
                    case .success(let image):
                        image
                            .resizable()
                            .scaledToFill()
                    case .failure:
                        Image(systemName: "play.rectangle.fill")
                            .font(.largeTitle)
                            .foregroundColor(.secondary)
                    case .empty:
                        ProgressView()
                            .tint(.red)
                    @unknown default:
                        EmptyView()
                    }
                }
            } else {
                Image(systemName: "play.rectangle.fill")
                    .font(.largeTitle)
                    .foregroundColor(.secondary)
            }

            if let formatted = TubeFormatters.formatDuration(durationISO) {
                Text(formatted)
                    .font(.caption2.weight(.bold))
                    .monospacedDigit()
                    .foregroundColor(.white)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 3)
                    .background(
                        RoundedRectangle(cornerRadius: 5)
                            .fill(formatted == "LIVE" ? Color.red : Color.black.opacity(0.82))
                    )
                    .padding(8)
            }
        }
        .aspectRatio(16 / 9, contentMode: .fit)
        .clipped()
    }
}
