import SwiftUI

struct QuickPlaySheet: View {
    @EnvironmentObject private var settings: AppSettings
    @Environment(\.dismiss) private var dismiss

    @State private var inputText = ""
    @State private var errorMessage: String?

    let onSelectVideo: (VideoItem) -> Void
    private let api = YouTubeAPIService()

    var body: some View {
        let l10n = settings.l10n

        NavigationStack {
            VStack(alignment: .leading, spacing: 16) {
                Text(l10n.quickPlaySubtitle)
                    .font(.subheadline)
                    .foregroundColor(.secondary)

                TextField(l10n.quickPlayPlaceholder, text: $inputText)
                    .textFieldStyle(.roundedBorder)
                    .autocapitalization(.none)
                    .disableAutocorrection(true)
                    .keyboardType(.URL)
                    .submitLabel(.go)
                    .onSubmit(openVideo)

                if let errorMessage {
                    Text(errorMessage)
                        .font(.footnote)
                        .foregroundColor(.red)
                }

                Button(action: openVideo) {
                    Label(l10n.play, systemImage: "play.fill")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(RoundedRectangle(cornerRadius: 12).fill(Color.red))
                        .foregroundColor(.white)
                }

                Spacer()
            }
            .padding()
            .navigationTitle(l10n.quickPlayTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(l10n.cancel) { dismiss() }
                }
            }
        }
    }

    private func openVideo() {
        let l10n = settings.l10n
        guard let videoID = TubeFormatters.extractVideoID(from: inputText) else {
            errorMessage = l10n.invalidVideoURL
            return
        }

        errorMessage = nil
        let initial = VideoItem.placeholder(videoID: videoID)

        if settings.hasAPIKey {
            Task {
                if let fetched = try? await api.fetchVideoDetails(apiKey: settings.apiKey, id: videoID) {
                    dismiss()
                    onSelectVideo(fetched)
                } else {
                    dismiss()
                    onSelectVideo(initial)
                }
            }
        } else {
            dismiss()
            onSelectVideo(initial)
        }
    }
}
