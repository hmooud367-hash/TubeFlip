import SwiftUI

struct VideoCardView: View {
    let video: VideoItem
    let l10n: L10n
    var compact: Bool = false

    var body: some View {
        if compact {
            compactLayout
        } else {
            fullLayout
        }
    }

    private var fullLayout: some View {
        VStack(alignment: .leading, spacing: 10) {
            RemoteThumbnailView(url: video.bestThumbnailURL, durationISO: video.durationISO)
                .cornerRadius(12)

            HStack(alignment: .top, spacing: 12) {
                ChannelBadgeView(channelTitle: video.channelTitle)

                VStack(alignment: .leading, spacing: 4) {
                    Text(video.title)
                        .font(.subheadline.weight(.semibold))
                        .foregroundColor(.primary)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)

                    Text(metaSubtitle)
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .lineLimit(1)
                }

                Spacer(minLength: 0)
            }
            .padding(.horizontal, 4)
        }
        .contentShape(Rectangle())
    }

    private var compactLayout: some View {
        HStack(alignment: .top, spacing: 12) {
            RemoteThumbnailView(url: video.bestThumbnailURL, durationISO: video.durationISO)
                .frame(width: 152)
                .cornerRadius(10)

            VStack(alignment: .leading, spacing: 4) {
                Text(video.title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundColor(.primary)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)

                Text(video.channelTitle)
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .lineLimit(1)

                if let extra = compactMeta {
                    Text(extra)
                        .font(.caption2)
                        .foregroundColor(.secondary)
                        .lineLimit(1)
                }
            }

            Spacer(minLength: 0)
        }
        .contentShape(Rectangle())
    }

    private var metaSubtitle: String {
        var parts: [String] = []
        if !video.channelTitle.isEmpty {
            parts.append(video.channelTitle)
        }
        if let views = TubeFormatters.formatCompactCount(video.viewCount, isArabic: l10n.isArabic) {
            parts.append("\(views) \(l10n.viewsWord)")
        }
        if let date = TubeFormatters.formatRelativeDate(video.publishedAt, isArabic: l10n.isArabic) {
            parts.append(date)
        }
        return parts.joined(separator: " • ")
    }

    private var compactMeta: String? {
        var parts: [String] = []
        if let views = TubeFormatters.formatCompactCount(video.viewCount, isArabic: l10n.isArabic) {
            parts.append("\(views) \(l10n.viewsWord)")
        }
        if let date = TubeFormatters.formatRelativeDate(video.publishedAt, isArabic: l10n.isArabic) {
            parts.append(date)
        }
        return parts.isEmpty ? nil : parts.joined(separator: " • ")
    }
}

struct ChannelBadgeView: View {
    let channelTitle: String

    private var initials: String {
        let trimmed = channelTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let first = trimmed.first else { return "Y" }
        return String(first).uppercased()
    }

    private var badgeColor: Color {
        let palette: [Color] = [.red, .blue, .teal, .indigo, .orange, .pink, .purple]
        let hash = abs(channelTitle.unicodeScalars.reduce(0) { $0 + Int($1.value) })
        return palette[hash % palette.count]
    }

    var body: some View {
        ZStack {
            Circle()
                .fill(badgeColor.gradient)
            Text(initials)
                .font(.subheadline.weight(.bold))
                .foregroundColor(.white)
        }
        .frame(width: 36, height: 36)
    }
}
