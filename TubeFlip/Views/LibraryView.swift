import SwiftUI

struct LibraryView: View {
    @EnvironmentObject private var settings: AppSettings
    @EnvironmentObject private var library: LocalLibraryStore

    let onSelectVideo: (VideoItem) -> Void
    let onOpenQuickPlay: () -> Void

    @State private var sectionIndex = 0
    @State private var showClearHistoryConfirm = false

    var body: some View {
        let l10n = settings.l10n

        NavigationStack {
            VStack(spacing: 12) {
                // Quick Play by URL/ID banner
                Button(action: onOpenQuickPlay) {
                    HStack(spacing: 12) {
                        Image(systemName: "link.circle.fill")
                            .font(.title2)
                            .foregroundColor(.red)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(l10n.quickPlayTitle)
                                .font(.subheadline.weight(.semibold))
                                .foregroundColor(.primary)
                            Text(l10n.quickPlaySubtitle)
                                .font(.caption)
                                .foregroundColor(.secondary)
                                .lineLimit(2)
                        }
                        Spacer()
                        Image(systemName: "chevron.forward")
                            .font(.caption.weight(.bold))
                            .foregroundColor(.secondary)
                    }
                    .padding(14)
                    .background(
                        RoundedRectangle(cornerRadius: 14)
                            .fill(Color.secondary.opacity(0.14))
                    )
                }
                .padding(.horizontal)
                .padding(.top, 4)

                Picker("", selection: $sectionIndex) {
                    Text("\(l10n.favoritesTitle) (\(library.favorites.count))").tag(0)
                    Text("\(l10n.historyTitle) (\(library.history.count))").tag(1)
                }
                .pickerStyle(.segmented)
                .padding(.horizontal)

                if sectionIndex == 0 {
                    favoritesList(l10n: l10n)
                } else {
                    historyList(l10n: l10n)
                }
            }
            .navigationTitle(l10n.tabLibrary)
            .toolbar {
                if sectionIndex == 1 && !library.history.isEmpty {
                    ToolbarItem(placement: .navigationBarTrailing) {
                        Button(role: .destructive) {
                            showClearHistoryConfirm = true
                        } label: {
                            Image(systemName: "trash")
                        }
                    }
                }
            }
            .confirmationDialog(l10n.clearHistoryConfirm, isPresented: $showClearHistoryConfirm, titleVisibility: .visible) {
                Button(l10n.clear, role: .destructive) {
                    library.clearHistory()
                }
                Button(l10n.cancel, role: .cancel) {}
            }
        }
    }

    @ViewBuilder
    private func favoritesList(l10n: L10n) -> some View {
        if library.favorites.isEmpty {
            emptyState(icon: "bookmark", text: l10n.emptyFavorites)
        } else {
            List {
                ForEach(library.favorites) { video in
                    Button {
                        onSelectVideo(video)
                    } label: {
                        VideoCardView(video: video, l10n: l10n, compact: true)
                    }
                    .buttonStyle(.plain)
                    .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16))
                }
                .onDelete { offsets in
                    library.removeFavorite(at: offsets)
                }
            }
            .listStyle(.plain)
        }
    }

    @ViewBuilder
    private func historyList(l10n: L10n) -> some View {
        if library.history.isEmpty {
            emptyState(icon: "clock", text: l10n.emptyHistory)
        } else {
            List {
                ForEach(library.history) { video in
                    Button {
                        onSelectVideo(video)
                    } label: {
                        VideoCardView(video: video, l10n: l10n, compact: true)
                    }
                    .buttonStyle(.plain)
                    .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16))
                }
            }
            .listStyle(.plain)
        }
    }

    private func emptyState(icon: String, text: String) -> some View {
        VStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 46))
                .foregroundColor(.secondary.opacity(0.65))
            Text(text)
                .font(.subheadline)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
