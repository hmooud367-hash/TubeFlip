import Foundation

enum TubeFormatters {
    /// Formats ISO-8601 duration strings returned by YouTube Data API (e.g. "PT1H02M15S" -> "1:02:15").
    static func formatDuration(_ iso: String?) -> String? {
        guard let iso = iso, !iso.isEmpty else { return nil }
        if iso == "P0D" { return "LIVE" }

        let pattern = #"PT(?:(\d+)H)?(?:(\d+)M)?(?:(\d+)S)?"#
        guard let regex = try? NSRegularExpression(pattern: pattern),
              let match = regex.firstMatch(in: iso, range: NSRange(iso.startIndex..., in: iso)) else {
            return nil
        }

        func value(at group: Int) -> Int {
            guard let range = Range(match.range(at: group), in: iso) else { return 0 }
            return Int(iso[range]) ?? 0
        }

        let hours = value(at: 1)
        let minutes = value(at: 2)
        let seconds = value(at: 3)

        if hours > 0 {
            return String(format: "%d:%02d:%02d", hours, minutes, seconds)
        }
        return String(format: "%d:%02d", minutes, seconds)
    }

    /// Formats large numeric strings (view counts, likes) compactly.
    static func formatCompactCount(_ raw: String?, isArabic: Bool) -> String? {
        guard let raw = raw, let value = Double(raw) else { return nil }

        if value >= 1_000_000_000 {
            let num = formattedNumber(value / 1_000_000_000)
            return isArabic ? "\(num) مليار" : "\(num)B"
        } else if value >= 1_000_000 {
            let num = formattedNumber(value / 1_000_000)
            return isArabic ? "\(num) مليون" : "\(num)M"
        } else if value >= 1_000 {
            let num = formattedNumber(value / 1_000)
            return isArabic ? "\(num) ألف" : "\(num)K"
        }
        return "\(Int(value))"
    }

    private static func formattedNumber(_ value: Double) -> String {
        if value >= 10 || value.truncatingRemainder(dividingBy: 1) == 0 {
            return String(format: "%.0f", value)
        }
        return String(format: "%.1f", value)
    }

    /// Formats ISO-8601 publishedAt timestamps relative to now.
    static func formatRelativeDate(_ isoDate: String?, isArabic: Bool) -> String? {
        guard let isoDate = isoDate else { return nil }
        let parser = ISO8601DateFormatter()
        parser.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        var date = parser.date(from: isoDate)
        if date == nil {
            parser.formatOptions = [.withInternetDateTime]
            date = parser.date(from: isoDate)
        }
        guard let resolved = date else { return nil }

        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .short
        formatter.locale = Locale(identifier: isArabic ? "ar_SA" : "en_US")
        return formatter.localizedString(for: resolved, relativeTo: Date())
    }

    /// Formats playback speed cleanly (e.g. 1.0 -> "1x", 1.25 -> "1.25x", 3.5 -> "3.5x").
    static func formatSpeed(_ speed: Double) -> String {
        if abs(speed - speed.rounded()) < 0.005 {
            return "\(Int(speed.rounded()))x"
        }
        let roundedTwo = (speed * 100).rounded() / 100
        if abs(roundedTwo * 10 - (roundedTwo * 10).rounded()) < 0.005 {
            return String(format: "%.1fx", roundedTwo)
        }
        return String(format: "%.2fx", roundedTwo)
    }

    /// Extracts an 11-character YouTube video ID from a URL or bare ID string.
    static func extractVideoID(from input: String) -> String? {
        let trimmed = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }

        // Direct 11-character video ID
        let idRegex = try? NSRegularExpression(pattern: #"^[a-zA-Z0-9_-]{11}$"#)
        if let idRegex = idRegex,
           idRegex.firstMatch(in: trimmed, range: NSRange(trimmed.startIndex..., in: trimmed)) != nil {
            return trimmed
        }

        // URL parsing
        var urlString = trimmed
        if !urlString.lowercased().hasPrefix("http://") && !urlString.lowercased().hasPrefix("https://") {
            urlString = "https://" + urlString
        }
        guard let url = URL(string: urlString) else { return nil }

        let host = (url.host ?? "").lowercased()
        let pathParts = url.pathComponents.filter { $0 != "/" }

        // youtu.be/<id>
        if host.contains("youtu.be"), let first = pathParts.first, first.count == 11 {
            return first
        }

        // youtube.com/watch?v=<id>
        if let components = URLComponents(url: url, resolvingAgainstBaseURL: false),
           let v = components.queryItems?.first(where: { $0.name == "v" })?.value,
           v.count == 11 {
            return v
        }

        // /shorts/<id>, /embed/<id>, /live/<id>
        if let first = pathParts.first,
           ["shorts", "embed", "live", "v"].contains(first),
           pathParts.count >= 2,
           pathParts[1].count == 11 {
            return pathParts[1]
        }

        return nil
    }
}
