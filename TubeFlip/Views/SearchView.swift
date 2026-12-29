import SwiftUI

struct SearchView: View {
    @EnvironmentObject private var settings: AppSettings
    @EnvironmentObject private var library: LocalLibraryStore

    let onSelectVideo: (VideoItem) -> Void
    let onOpenSettings: () -> Void
    let onOpenQuickPlay: () -> Void

    @State private var query = ""
    @State private var submittedQuery = ""
    @State private var sortOrder: SearchSortOrder = .relevance
    @State private var results: [VideoItem] = []
    @State private var nextPageToken: String?
    @State private var isLoading = false
    @State private var isLoadingMore = false
    @State private var errorMessage: String?

    private let api = YouTubeAPIService()

    var body: some View {
        let l10n = settings.l10n

        NavigationStack {
            VStack(spacing: 0) {
                if !settings.hasAPIKey {
                    ScrollView {
                        APIKeyBannerView(
                            l10n: l10n,
                            onOpenSettings: onOpenSettings,
                            onQuickPlay: onOpenQuickPlay
                        )
                        .padding(.top, 16)
                    }
                } else {
                    if !submittedQuery.isEmpty {
                        Picker("", selection: $sortOrder) {
                            ForEach(SearchSortOrder.allCases) { order in
                                Text(order.title(l10n: l10n)).tag(order)
                            }
                        }
                        .pickerStyle(.segmented)
                        .padding(.horizontal)
                        .padding(.vertical, 8)
                        .onChange(of: sortOrder) { _ in
                            Task { await performSearch(reset: true) }
                        }
                    }

                    contentView(l10n: l10n)
                }
            }
            .navigationTitle(l10n.tabSearch)
            .searchable(text: $query, prompt: l10n.searchPlaceholder)
            .onSubmit(of: .search) {
                submit(query)
            }
            .onChange(of: query) { newValue in
                if newValue.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    submittedQuery = ""
                    results = []
                    nextPageToken = nil
                    errorMessage = nil
                }
            }
        }
    }

    @ViewBuilder
    private func contentView(l10n: L10n) -> some View {
        if isLoading && results.isEmpty {
            Spacer()
            ProgressView(l10n.loading)
            Spacer()
        } else if let errorMessage, results.isEmpty {
            VStack(spacing: 12) {
                Image(systemName: "wifi.exclamationmark")
                    .font(.largeTitle)
                    .foregroundColor(.orange)
                Text(errorMessage)
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)
                Button(l10n.retry) {
                    Task { await performSearch(reset: true) }
                }
                .buttonStyle(.borderedProminent)
                .tint(.red)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else if submittedQuery.isEmpty {
            recentSearchesView(l10n: l10n)
        } else if results.isEmpty {
            VStack(spacing: 10) {
                Image(systemName: "magnifyingglass")
                    .font(.largeTitle)
                    .foregroundColor(.secondary)
                Text(l10n.noResultsTitle)
                    .font(.headline)
                Text(l10n.noResultsSubtitle)
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .padding()
        } else {
            ScrollView {
                LazyVStack(spacing: 18) {
                    ForEach(results) { video in
                        Button {
                            onSelectVideo(video)
                        } label: {
                            VideoCardView(video: video, l10n: l10n)
                        }
                        .buttonStyle(.plain)
                    }

                    if nextPageToken != nil {
                        Button {
                            Task { await performSearch(reset: false) }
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
                .padding()
            }
        }
    }

    @ViewBuilder
    private func recentSearchesView(l10n: L10n) -> some View {
        if library.recentSearches.isEmpty {
            VStack(spacing: 10) {
                Image(systemName: "magnifyingglass.circle")
                    .font(.system(size: 52))
                    .foregroundColor(.secondary.opacity(0.7))
                Text(l10n.searchEmptyTitle)
                    .font(.headline)
                Text(l10n.searchEmptySubtitle)
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 32)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            List {
                Section(l10n.recentSearches) {
                    ForEach(library.recentSearches, id: \.self) { term in
                        Button {
                            query = term
                            submit(term)
                        } label: {
                            HStack(spacing: 12) {
                                Image(systemName: "clock.arrow.circlepath")
                                    .foregroundColor(.secondary)
                                Text(term)
                                    .foregroundColor(.primary)
                                Spacer()
                                Image(systemName: "arrow.up.left")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                        }
                        .swipeActions {
                            Button(role: .destructive) {
                                library.removeSearch(term)
                            } label: {
                                Label(l10n.delete, systemImage: "trash")
                            }
                        }
                    }
                }
            }
            .listStyle(.insetGrouped)
        }
    }

    private func submit(_ text: String) {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }

        // If user pasted a direct YouTube URL, open it directly!
        if let directID = TubeFormatters.extractVideoID(from: trimmed) {
            onSelectVideo(VideoItem.placeholder(videoID: directID))
            return
        }

        submittedQuery = trimmed
        library.recordSearch(trimmed)
        Task { await performSearch(reset: true) }
    }

    @MainActor
    private func performSearch(reset: Bool) async {
        guard settings.hasAPIKey, !submittedQuery.isEmpty else { return }

        if reset {
            isLoading = true
            errorMessage = nil
        } else {
            guard !isLoadingMore, nextPageToken != nil else { return }
            isLoadingMore = true
        }

        do {
            let page = try await api.searchVideos(
                apiKey: settings.apiKey,
                query: submittedQuery,
                regionCode: settings.regionCode,
                order: sortOrder,
                pageToken: reset ? nil : nextPageToken
            )
            if reset {
                results = page.items
            } else {
                let existingIDs = Set(results.map(\.id))
                results.append(contentsOf: page.items.filter { !existingIDs.contains($0.id) })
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
