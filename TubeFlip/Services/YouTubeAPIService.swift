import Foundation

enum YouTubeAPIError: LocalizedError {
    case missingAPIKey
    case invalidURL
    case badResponse(Int, String)
    case decodingError

    func localizedMessage(isArabic: Bool) -> String {
        switch self {
        case .missingAPIKey:
            return isArabic
                ? "مفتاح YouTube Data API v3 غير مضاف. أضفه من الإعدادات."
                : "YouTube Data API v3 key is missing. Add it in Settings."
        case .invalidURL:
            return isArabic ? "رابط الطلب غير صالح." : "Invalid request URL."
        case .badResponse(let code, let detail):
            if code == 403 && detail.lowercased().contains("quota") {
                return isArabic
                    ? "تم استهلاك الحصة اليومية لمفتاح API (Quota Exceeded)."
                    : "API daily quota exceeded."
            }
            if code == 400 || code == 403 {
                return isArabic
                    ? "رفض الخادم الطلب (\(code)): تحقق من صحة مفتاح API وتفعيل YouTube Data API v3."
                    : "API rejected request (\(code)): \(detail)"
            }
            return isArabic
                ? "خطأ في الاتصال بالخادم (\(code)): \(detail)"
                : "Server error (\(code)): \(detail)"
        case .decodingError:
            return isArabic
                ? "تعذّر قراءة البيانات المستلمة من YouTube."
                : "Failed to parse YouTube API response."
        }
    }

    var errorDescription: String? {
        localizedMessage(isArabic: true)
    }
}

final class YouTubeAPIService {
    private let baseURL = "https://www.googleapis.com/youtube/v3"
    private let session: URLSession

    init(session: URLSession = .shared) {
        self.session = session
    }

    // MARK: - Popular / Trending Feed
    func fetchMostPopular(
        apiKey: String,
        regionCode: String,
        categoryId: String? = nil,
        pageToken: String? = nil,
        maxResults: Int = 20
    ) async throws -> VideoPage {
        let key = try validatedKey(apiKey)
        var items: [URLQueryItem] = [
            URLQueryItem(name: "part", value: "snippet,contentDetails,statistics"),
            URLQueryItem(name: "chart", value: "mostPopular"),
            URLQueryItem(name: "regionCode", value: regionCode),
            URLQueryItem(name: "maxResults", value: String(maxResults)),
            URLQueryItem(name: "key", value: key)
        ]
        if let categoryId, !categoryId.isEmpty {
            items.append(URLQueryItem(name: "videoCategoryId", value: categoryId))
        }
        if let pageToken, !pageToken.isEmpty {
            items.append(URLQueryItem(name: "pageToken", value: pageToken))
        }

        let response: YTListResponse<YTVideoResource> = try await request(path: "/videos", queryItems: items)
        return VideoPage(
            items: (response.items ?? []).map { $0.toVideoItem() },
            nextPageToken: response.nextPageToken
        )
    }

    // MARK: - Search Videos (with enriched duration & statistics)
    func searchVideos(
        apiKey: String,
        query: String,
        regionCode: String,
        order: SearchSortOrder = .relevance,
        pageToken: String? = nil,
        maxResults: Int = 20
    ) async throws -> VideoPage {
        let key = try validatedKey(apiKey)
        var items: [URLQueryItem] = [
            URLQueryItem(name: "part", value: "snippet"),
            URLQueryItem(name: "type", value: "video"),
            URLQueryItem(name: "q", value: query),
            URLQueryItem(name: "order", value: order.rawValue),
            URLQueryItem(name: "regionCode", value: regionCode),
            URLQueryItem(name: "safeSearch", value: "moderate"),
            URLQueryItem(name: "maxResults", value: String(maxResults)),
            URLQueryItem(name: "key", value: key)
        ]
        if let pageToken, !pageToken.isEmpty {
            items.append(URLQueryItem(name: "pageToken", value: pageToken))
        }

        let searchResponse: YTListResponse<YTSearchResource> = try await request(path: "/search", queryItems: items)
        let ids = (searchResponse.items ?? []).compactMap { $0.id.videoId }

        guard !ids.isEmpty else {
            return VideoPage(items: [], nextPageToken: nil)
        }

        let details = try await fetchVideosByIDs(apiKey: key, ids: ids)
        let detailMap = Dictionary(uniqueKeysWithValues: details.map { ($0.id, $0) })
        let ordered = ids.compactMap { detailMap[$0] }

        return VideoPage(
            items: ordered,
            nextPageToken: searchResponse.nextPageToken
        )
    }

    // MARK: - Fetch Video Details by ID(s)
    func fetchVideoDetails(apiKey: String, id: String) async throws -> VideoItem? {
        let list = try await fetchVideosByIDs(apiKey: apiKey, ids: [id])
        return list.first
    }

    func fetchVideosByIDs(apiKey: String, ids: [String]) async throws -> [VideoItem] {
        let key = try validatedKey(apiKey)
        guard !ids.isEmpty else { return [] }
        let items: [URLQueryItem] = [
            URLQueryItem(name: "part", value: "snippet,contentDetails,statistics"),
            URLQueryItem(name: "id", value: ids.joined(separator: ",")),
            URLQueryItem(name: "key", value: key)
        ]
        let response: YTListResponse<YTVideoResource> = try await request(path: "/videos", queryItems: items)
        return (response.items ?? []).map { $0.toVideoItem() }
    }

    // MARK: - Related Videos (avoids deprecated relatedToVideoId param)
    func fetchRelatedVideos(
        apiKey: String,
        for video: VideoItem,
        regionCode: String
    ) async throws -> [VideoItem] {
        let words = video.title
            .components(separatedBy: CharacterSet.alphanumerics.inverted)
            .filter { $0.count >= 3 }
            .prefix(4)
            .joined(separator: " ")

        let query = words.isEmpty ? video.channelTitle : words
        guard !query.isEmpty else { return [] }

        let page = try await searchVideos(
            apiKey: apiKey,
            query: query,
            regionCode: regionCode,
            order: .relevance,
            maxResults: 12
        )
        return page.items.filter { $0.id != video.id }
    }

    // MARK: - Networking Core
    private func validatedKey(_ apiKey: String) throws -> String {
        let trimmed = apiKey.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { throw YouTubeAPIError.missingAPIKey }
        return trimmed
    }

    private func request<T: Decodable>(path: String, queryItems: [URLQueryItem]) async throws -> T {
        guard var components = URLComponents(string: baseURL + path) else {
            throw YouTubeAPIError.invalidURL
        }
        components.queryItems = queryItems
        guard let url = components.url else {
            throw YouTubeAPIError.invalidURL
        }

        var req = URLRequest(url: url)
        req.timeoutInterval = 20

        let (data, response) = try await session.data(for: req)
        guard let http = response as? HTTPURLResponse else {
            throw YouTubeAPIError.badResponse(-1, "No HTTP response")
        }

        guard (200...299).contains(http.statusCode) else {
            let apiMsg = (try? JSONDecoder().decode(YTAPIErrorEnvelope.self, from: data))?.error?.message
            throw YouTubeAPIError.badResponse(http.statusCode, apiMsg ?? HTTPURLResponse.localizedString(forStatusCode: http.statusCode))
        }

        do {
            return try JSONDecoder().decode(T.self, from: data)
        } catch {
            throw YouTubeAPIError.decodingError
        }
    }
}
