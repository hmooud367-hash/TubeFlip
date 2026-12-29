import Foundation

@MainActor
final class LocalLibraryStore: ObservableObject {
    @Published private(set) var favorites: [VideoItem] = []
    @Published private(set) var history: [VideoItem] = []
    @Published private(set) var recentSearches: [String] = []
    @Published private(set) var mirroredVideoIDs: Set<String> = []

    private enum Keys {
        static let favorites = "tubeflip.library.favorites"
        static let history = "tubeflip.library.history"
        static let recentSearches = "tubeflip.library.recentSearches"
        static let mirroredVideoIDs = "tubeflip.library.mirroredVideoIDs"
    }

    init() {
        let defaults = UserDefaults.standard
        if let data = defaults.data(forKey: Keys.favorites),
           let decoded = try? JSONDecoder().decode([VideoItem].self, from: data) {
            favorites = decoded
        }
        if let data = defaults.data(forKey: Keys.history),
           let decoded = try? JSONDecoder().decode([VideoItem].self, from: data) {
            history = decoded
        }
        recentSearches = defaults.stringArray(forKey: Keys.recentSearches) ?? []
        mirroredVideoIDs = Set(defaults.stringArray(forKey: Keys.mirroredVideoIDs) ?? [])
    }

    // MARK: - Favorites
    func isFavorite(_ video: VideoItem) -> Bool {
        favorites.contains { $0.id == video.id }
    }

    func toggleFavorite(_ video: VideoItem) {
        if let idx = favorites.firstIndex(where: { $0.id == video.id }) {
            favorites.remove(at: idx)
        } else {
            favorites.insert(video, at: 0)
        }
        persist(favorites, key: Keys.favorites)
    }

    func removeFavorite(at offsets: IndexSet) {
        favorites.remove(atOffsets: offsets)
        persist(favorites, key: Keys.favorites)
    }

    // MARK: - History
    func recordWatch(_ video: VideoItem) {
        history.removeAll { $0.id == video.id }
        history.insert(video, at: 0)
        if history.count > 100 {
            history = Array(history.prefix(100))
        }
        persist(history, key: Keys.history)
    }

    func clearHistory() {
        history = []
        UserDefaults.standard.removeObject(forKey: Keys.history)
    }

    // MARK: - Search History
    func recordSearch(_ query: String) {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        recentSearches.removeAll { $0.caseInsensitiveCompare(trimmed) == .orderedSame }
        recentSearches.insert(trimmed, at: 0)
        if recentSearches.count > 20 {
            recentSearches = Array(recentSearches.prefix(20))
        }
        UserDefaults.standard.set(recentSearches, forKey: Keys.recentSearches)
    }

    func removeSearch(_ query: String) {
        recentSearches.removeAll { $0 == query }
        UserDefaults.standard.set(recentSearches, forKey: Keys.recentSearches)
    }

    func clearSearchHistory() {
        recentSearches = []
        UserDefaults.standard.removeObject(forKey: Keys.recentSearches)
    }

    // MARK: - Per-Video Mirror Memory
    func isMirrored(videoID: String) -> Bool {
        mirroredVideoIDs.contains(videoID)
    }

    func setMirrored(_ mirrored: Bool, for videoID: String) {
        if mirrored {
            mirroredVideoIDs.insert(videoID)
        } else {
            mirroredVideoIDs.remove(videoID)
        }
        UserDefaults.standard.set(Array(mirroredVideoIDs), forKey: Keys.mirroredVideoIDs)
    }

    private func persist<T: Encodable>(_ value: T, key: String) {
        if let encoded = try? JSONEncoder().encode(value) {
            UserDefaults.standard.set(encoded, forKey: key)
        }
    }
}
