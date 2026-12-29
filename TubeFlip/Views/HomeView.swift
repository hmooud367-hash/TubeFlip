import SwiftUI

struct HomeView: View {
    @EnvironmentObject private var settings: AppSettings

    let onSelectVideo: (VideoItem) -> Void
    let onOpenSettings: () -> Void
    let onOpenQuickPlay: () -> Void

    @State private var selectedCategory: VideoCategory = .all
    @State private var videos: [VideoItem] = []
    @State private var nextPageToken: String?
    @State private var isLoading = false
    @State private var isLoadingMore = false
    @State private var errorMessage: String?

    private let api = YouTubeAPIService()

    var body: some View {
        let l10n = settings.l10n

        NavigationStack {
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 18) {
                    if !settings.hasAPIKey {
                        APIKeyBannerView(
                            l10n: l10n,
                            onOpenSettings: onOpenSettings,
                            onQuickPlay: onOpenQuickPlay
                        )
                        .padding(.top, 8)
                    } else {
                        categoryStrip(l10n: l10n)

                        if isLoading && videos.isEmpty {
                            ProgressView(l10n.loading)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 60)
                        } else if let errorMessage, videos.isEmpty {
                            errorStateView(message: errorMessage, l10n: l10n)
                        } else {
                            LazyVStack(spacing: 20) {
                                ForEach(videos) { video in
                                    Button {
                                        onSelectVideo(video)
                                    } label: {
                                        VideoCardView(video: video, l10n: l10n)
                                    }
                                    .buttonStyle(.plain)
                                }

                                if nextPageToken != nil {
                                    Button {
                                        Task { await loadFeed(reset: false) }
                                    } label: {
                                        HStack(spacing: 8) {
                                            if isLoadingMore {
                                                ProgressView()
                                            }
                                            Text(l10n.loadMore)
                                                .font(.subheadline.weight(.semibold))
                                        }
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 12)
                                        .background(
                                            RoundedRectangle(cornerRadius: 12)
                                                .fill(Color.secondary.opacity(0.16))
                                        )
                                    }
                                    .disabled(isLoadingMore)
                                }
                            }
                            .padding(.horizontal)
                        }
                    }
                }
                .padding(.bottom, 24)
            }
            .refreshable {
                await loadFeed(reset: true)
            }
            .navigationTitle("")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    HStack(spacing: 6) {
                        Image(systemName: "play.rectangle.fill")
                            .font(.title3)
                            .foregroundColor(.red)
                        Text("TubeFlip")
                            .font(.title3.weight(.bold))
                        Image(systemName: "arrow.left.and.right")
                            .font(.caption.weight(.bold))
                            .foregroundColor(.red)
                    }
                }

                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(action: onOpenQuickPlay) {
                        Image(systemName: "link.badge.plus")
                            .font(.body.weight(.semibold))
                    }
                    .accessibilityLabel(l10n.quickPlayTitle)
                }
            }
            .task(id: "\(settings.apiKey)-\(settings.regionCode)-\(selectedCategory.rawValue)") {
                if settings.hasAPIKey {
                    await loadFeed(reset: true)
                } else {
                    videos = []
                    nextPageToken = nil
                    errorMessage = nil
                }
            }
        }
    }

    private func categoryStrip(l10n: L10n) -> some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(VideoCategory.allCases) { category in
                    let isSelected = selectedCategory == category
                    Button {
                        withAnimation(.easeInOut(duration: 0.15)) {
                            selectedCategory = category
                        }
                    } label: {
                        Text(category.title(l10n: l10n))
                            .font(.subheadline.weight(.semibold))
                            .padding(.horizontal, 14)
                            .padding(.vertical, 8)
                            .background(
                                Capsule()
                                    .fill(isSelected ? Color.red : Color.secondary.opacity(0.18))
                            )
                            .foregroundColor(isSelected ? .white : .primary)
                    }
                }
            }
            .padding(.horizontal)
            .padding(.top, 4)
        }
    }

    private func errorStateView(message: String, l10n: L10n) -> some View {
        VStack(spacing: 12) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.largeTitle)
                .foregroundColor(.orange)
            Text(message)
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 24)
            Button {
                Task { await loadFeed(reset: true) }
            } label: {
                Label(l10n.retry, systemImage: "arrow.clockwise")
                    .font(.subheadline.weight(.semibold))
                    .padding(.horizontal, 18)
                    .padding(.vertical, 10)
                    .background(Capsule().fill(Color.red))
                    .foregroundColor(.white)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 48)
    }

    @MainActor
    private func loadFeed(reset: Bool) async {
        guard settings.hasAPIKey else { return }
        if reset {
            isLoading = true
            errorMessage = nil
        } else {
            guard !isLoadingMore, nextPageToken != nil else { return }
            isLoadingMore = true
        }

        do {
            let page = try await api.fetchMostPopular(
                apiKey: settings.apiKey,
                regionCode: settings.regionCode,
                categoryId: selectedCategory.categoryIdParameter,
                pageToken: reset ? nil : nextPageToken
            )
            if reset {
                videos = page.items
            } else {
                let existingIDs = Set(videos.map(\.id))
                videos.append(contentsOf: page.items.filter { !existingIDs.contains($0.id) })
            }
            nextPageToken = page.nextPageToken
        } catch let apiError as YouTubeAPIError {
            errorMessage = apiError.localizedMessage(isArabic: settings.language.isArabic)
        } catch {
            errorMessage = error.localizedDescription
        }

        isLoading = false
        isLoadingMore = false
    }
}
