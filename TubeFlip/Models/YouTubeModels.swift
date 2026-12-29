import Foundation

// MARK: - App Domain Model

struct VideoItem: Identifiable, Codable, Hashable {
    let id: String
    let title: String
    let description: String
    let channelId: String
    let channelTitle: String
    let publishedAt: String
    let thumbnailURL: String?
    let durationISO: String?
    let viewCount: String?
    let likeCount: String?

    var bestThumbnailURL: URL? {
        if let thumbnailURL, let url = URL(string: thumbnailURL) {
            return url
        }
        return URL(string: "https://i.ytimg.com/vi/\(id)/hqdefault.jpg")
    }

    var watchWebURL: URL {
        URL(string: "https://www.youtube.com/watch?v=\(id)")!
    }

    var appDeepLinkURL: URL? {
        URL(string: "youtube://www.youtube.com/watch?v=\(id)")
    }

    static func placeholder(videoID: String) -> VideoItem {
        VideoItem(
            id: videoID,
            title: "YouTube Video (\(videoID))",
            description: "",
            channelId: "",
            channelTitle: "YouTube",
            publishedAt: "",
            thumbnailURL: "https://i.ytimg.com/vi/\(videoID)/hqdefault.jpg",
            durationISO: nil,
            viewCount: nil,
            likeCount: nil
        )
    }
}

struct VideoPage {
    let items: [VideoItem]
    let nextPageToken: String?
}

enum VideoCategory: String, CaseIterable, Identifiable {
    case all = ""
    case tech = "28"
    case gaming = "20"
    case sports = "17"
    case music = "10"
    case news = "25"
    case education = "27"
    case entertainment = "24"

    var id: String { rawValue.isEmpty ? "all" : rawValue }

    var categoryIdParameter: String? {
        rawValue.isEmpty ? nil : rawValue
    }

    func title(l10n: L10n) -> String {
        switch self {
        case .all: return l10n.catAll
        case .tech: return l10n.catTech
        case .gaming: return l10n.catGaming
        case .sports: return l10n.catSports
        case .music: return l10n.catMusic
        case .news: return l10n.catNews
        case .education: return l10n.catEducation
        case .entertainment: return l10n.catEntertainment
        }
    }
}

enum SearchSortOrder: String, CaseIterable, Identifiable {
    case relevance
    case date
    case viewCount

    var id: String { rawValue }

    func title(l10n: L10n) -> String {
        switch self {
        case .relevance: return l10n.sortRelevance
        case .date: return l10n.sortDate
        case .viewCount: return l10n.sortViews
        }
    }
}

// MARK: - YouTube Data API v3 DTOs

struct YTListResponse<T: Decodable>: Decodable {
    let nextPageToken: String?
    let items: [T]?
}

struct YTAPIErrorEnvelope: Decodable {
    struct ErrorDetail: Decodable {
        let code: Int?
        let message: String?
    }
    let error: ErrorDetail?
}

struct YTVideoResource: Decodable {
    let id: String
    let snippet: YTSnippet
    let contentDetails: YTContentDetails?
    let statistics: YTStatistics?

    func toVideoItem() -> VideoItem {
        VideoItem(
            id: id,
            title: snippet.title,
            description: snippet.description ?? "",
            channelId: snippet.channelId ?? "",
            channelTitle: snippet.channelTitle ?? "",
            publishedAt: snippet.publishedAt ?? "",
            thumbnailURL: snippet.thumbnails?.bestURL,
            durationISO: contentDetails?.duration,
            viewCount: statistics?.viewCount,
            likeCount: statistics?.likeCount
        )
    }
}

struct YTSearchResource: Decodable {
    struct SearchID: Decodable {
        let videoId: String?
    }
    let id: SearchID
    let snippet: YTSnippet
}

struct YTSnippet: Decodable {
    let publishedAt: String?
    let channelId: String?
    let title: String
    let description: String?
    let thumbnails: YTThumbnails?
    let channelTitle: String?
}

struct YTThumbnails: Decodable {
    struct Thumbnail: Decodable {
        let url: String
    }

    let maxres: Thumbnail?
    let standard: Thumbnail?
    let high: Thumbnail?
    let medium: Thumbnail?
    let `default`: Thumbnail?

    var bestURL: String? {
        maxres?.url ?? standard?.url ?? high?.url ?? medium?.url ?? `default`?.url
    }
}

struct YTContentDetails: Decodable {
    let duration: String?
}

struct YTStatistics: Decodable {
    let viewCount: String?
    let likeCount: String?
}
