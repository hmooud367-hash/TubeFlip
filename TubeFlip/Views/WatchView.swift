import SwiftUI
import UIKit

struct WatchView: View {
    @EnvironmentObject private var settings: AppSettings
    @EnvironmentObject private var library: LocalLibraryStore
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL

    @State private var currentVideo: VideoItem
    @State private var isMirrored: Bool = false
    @State private var playbackSpeed: Double = 1.0
    @State private var isFullscreen: Bool = false
    @State private var showFullscreenHUD: Bool = true
    @State private var showSpeedSheet: Bool = false
    @State private var showFullDescription: Bool = false
    @State private var relatedVideos: [VideoItem] = []
    @State private var isLoadingRelated = false
    @State private var reloadToken = UUID()
    @StateObject private var playerBridge = PlayerCommandBridge()

    private let api = YouTubeAPIService()

    init(initialVideo: VideoItem) {
        _currentVideo = State(initialValue: initialVideo)
    }

    var body: some View {
        let l10n = settings.l10n

        GeometryReader { geo in
            let headerHeight: CGFloat = 48
            let playerHeight: CGFloat = isFullscreen
                ? geo.size.height
                : min(geo.size.width * 9 / 16, geo.size.height * 0.42)
            let playerTopOffset: CGFloat = isFullscreen ? 0 : headerHeight

            ZStack(alignment: .top) {
                Color(uiColor: isFullscreen ? .black : .systemBackground)
                    .ignoresSafeArea()

                // Portrait Header
                if !isFullscreen {
                    portraitHeader(l10n: l10n)
                        .frame(height: headerHeight)
                }

                // Portrait Scrollable Details & Related Videos
                if !isFullscreen {
                    portraitContent(l10n: l10n)
                        .padding(.top, headerHeight + playerHeight)
                }

                // Single persistent WKWebView player (never reloads when toggling fullscreen!)
                playerSurface
                    .frame(width: geo.size.width, height: playerHeight)
                    .background(Color.black)
                    .offset(y: playerTopOffset)
                    .zIndex(isFullscreen ? 1 : 2)

                // Floating HUD overlay when in custom fullscreen mode
                if isFullscreen {
                    fullscreenHUD(l10n: l10n)
                        .zIndex(3)
                }
            }
        }
        .statusBarHidden(isFullscreen)
        .onAppear {
            configureState(for: currentVideo)
            library.recordWatch(currentVideo)
            Task {
                await enrichCurrentVideoIfNeeded(currentVideo)
                await loadRelated(for: currentVideo)
            }
        }
        .onDisappear {
            OrientationManager.request(.allButUpsideDown)
        }
        .sheet(isPresented: $showSpeedSheet) {
            PlaybackSpeedSheet(speed: $playbackSpeed, l10n: l10n)
                .environment(\.layoutDirection, settings.language.layoutDirection)
                .environment(\.locale, settings.language.locale)
                .preferredColorScheme(settings.appearance.colorScheme)
                .presentationDetents([.medium, .large])
        }
    }

    // MARK: - Portrait Header
    private func portraitHeader(l10n: L10n) -> some View {
        HStack {
            Button {
                OrientationManager.request(.allButUpsideDown)
                dismiss()
            } label: {
                Image(systemName: "chevron.down")
                    .font(.headline.weight(.bold))
                    .foregroundColor(.primary)
                    .padding(8)
                    .background(Circle().fill(Color.secondary.opacity(0.18)))
            }

            Spacer()

            HStack(spacing: 8) {
                if isMirrored {
                    statusChip(text: l10n.flipButtonActive, icon: "arrow.left.and.right", color: .red)
                }
                if abs(playbackSpeed - 1.0) > 0.01 {
                    statusChip(
                        text: TubeFormatters.formatSpeed(playbackSpeed),
                        icon: "speedometer",
                        color: playbackSpeed > 2.0 ? .red : .orange
                    )
                }
            }

            Spacer()

            Button {
                reloadToken = UUID()
            } label: {
                Image(systemName: "arrow.clockwise")
                    .font(.subheadline.weight(.semibold))
                    .foregroundColor(.primary)
                    .padding(8)
                    .background(Circle().fill(Color.secondary.opacity(0.18)))
            }
            .accessibilityLabel(l10n.reloadPlayer)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
    }

    // MARK: - Portrait Content Below Player
    private func portraitContent(l10n: L10n) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                // Prominent Flip / Mirror + Speed + Fullscreen Controls Bar
                primaryControlBar(l10n: l10n)
                    .padding(.horizontal)
                    .padding(.top, 12)

                // Video Title & Meta
                VStack(alignment: .leading, spacing: 6) {
                    Text(currentVideo.title)
                        .font(.headline.weight(.bold))
                        .fixedSize(horizontal: false, vertical: true)

                    if !metaLine(l10n: l10n).isEmpty {
                        Text(metaLine(l10n: l10n))
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
                .padding(.horizontal)

                // Channel row
                HStack(spacing: 12) {
                    ChannelBadgeView(channelTitle: currentVideo.channelTitle)
                    Text(currentVideo.channelTitle)
                        .font(.subheadline.weight(.semibold))
                        .lineLimit(1)
                    Spacer()
                }
                .padding(.horizontal)

                // Secondary Action Pills (Save, Share, Open in YouTube/Safari)
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 10) {
                        let isFav = library.isFavorite(currentVideo)
                        Button {
                            UIImpactFeedbackGenerator(style: .light).impactOccurred()
                            library.toggleFavorite(currentVideo)
                        } label: {
                            Label(
                                isFav ? l10n.saved : l10n.save,
                                systemImage: isFav ? "bookmark.fill" : "bookmark"
                            )
                            .font(.subheadline.weight(.semibold))
                            .padding(.horizontal, 14)
                            .padding(.vertical, 9)
                            .background(Capsule().fill(isFav ? Color.red.opacity(0.2) : Color.secondary.opacity(0.16)))
                            .foregroundColor(isFav ? .red : .primary)
                        }

                        ShareLink(item: currentVideo.watchWebURL) {
                            Label(l10n.share, systemImage: "square.and.arrow.up")
                                .font(.subheadline.weight(.semibold))
                                .padding(.horizontal, 14)
                                .padding(.vertical, 9)
                                .background(Capsule().fill(Color.secondary.opacity(0.16)))
                                .foregroundColor(.primary)
                        }

                        Button {
                            if let deep = currentVideo.appDeepLinkURL, UIApplication.shared.canOpenURL(deep) {
                                openURL(deep)
                            } else {
                                openURL(currentVideo.watchWebURL)
                            }
                        } label: {
                            Label(l10n.openInYouTube, systemImage: "arrow.up.right.square")
                                .font(.subheadline.weight(.semibold))
                                .padding(.horizontal, 14)
                                .padding(.vertical, 9)
                                .background(Capsule().fill(Color.secondary.opacity(0.16)))
                                .foregroundColor(.primary)
                        }
                    }
                    .padding(.horizontal)
                }

                // Expandable description card
                if !currentVideo.description.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text(l10n.descriptionTitle)
                                .font(.subheadline.weight(.semibold))
                            Spacer()
                            Text(showFullDescription ? l10n.showLess : l10n.showMore)
                                .font(.caption.weight(.semibold))
                                .foregroundColor(.red)
                        }
                        Text(currentVideo.description)
                            .font(.footnote)
                            .foregroundColor(.secondary)
                            .lineLimit(showFullDescription ? nil : 3)
                    }
                    .padding(12)
                    .background(
                        RoundedRectangle(cornerRadius: 12)
                            .fill(Color.secondary.opacity(0.12))
                    )
                    .padding(.horizontal)
                    .onTapGesture {
                        withAnimation(.easeInOut(duration: 0.2)) {
                            showFullDescription.toggle()
                        }
                    }
                }

                // Fullscreen tip
                HStack(spacing: 8) {
                    Image(systemName: "info.circle")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    Text(l10n.fullscreenFlipNote)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                .padding(.horizontal)

                Divider()
                    .padding(.horizontal)

                // Related Videos
                if !relatedVideos.isEmpty || isLoadingRelated {
                    VStack(alignment: .leading, spacing: 12) {
                        Text(l10n.relatedVideos)
                            .font(.headline.weight(.bold))
                            .padding(.horizontal)

                        if isLoadingRelated && relatedVideos.isEmpty {
                            ProgressView()
                                .frame(maxWidth: .infinity)
                                .padding()
                        } else {
                            LazyVStack(spacing: 14) {
                                ForEach(relatedVideos) { video in
                                    Button {
                                        switchVideo(to: video)
                                    } label: {
                                        VideoCardView(video: video, l10n: l10n, compact: true)
                                    }
                                    .buttonStyle(.plain)
                                    .padding(.horizontal)
                                }
                            }
                        }
                    }
                }
            }
            .padding(.bottom, 32)
        }
    }

    // MARK: - Custom Fullscreen Floating HUD
    private func fullscreenHUD(l10n: L10n) -> some View {
        Group {
            if showFullscreenHUD {
                HStack(spacing: 10) {
                    // Exit Fullscreen
                    Button {
                        toggleFullscreen()
                    } label: {
                        Label(l10n.exitFullscreen, systemImage: "arrow.down.right.and.arrow.up.left")
                            .font(.subheadline.weight(.semibold))
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(Capsule().fill(Color.black.opacity(0.68)))
                            .foregroundColor(.white)
                    }

                    Spacer()

                    // Seek -10 / +10
                    Button {
                        playerBridge.seek(by: -10)
                    } label: {
                        Image(systemName: "gobackward.10")
                            .font(.subheadline.weight(.semibold))
                            .padding(8)
                            .background(Circle().fill(Color.black.opacity(0.68)))
                            .foregroundColor(.white)
                    }

                    Button {
                        playerBridge.seek(by: 10)
                    } label: {
                        Image(systemName: "goforward.10")
                            .font(.subheadline.weight(.semibold))
                            .padding(8)
                            .background(Circle().fill(Color.black.opacity(0.68)))
                            .foregroundColor(.white)
                    }

                    // Flip / Mirror Button inside fullscreen
                    Button(action: toggleMirror) {
                        Label(
                            l10n.flipTitle,
                            systemImage: "arrow.left.and.right.righttriangle.left.righttriangle.right.fill"
                        )
                        .font(.subheadline.weight(.bold))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(
                            Capsule().fill(isMirrored ? Color.red : Color.black.opacity(0.68))
                        )
                        .foregroundColor(.white)
                    }

                    // Speed Button inside fullscreen
                    Button {
                        showSpeedSheet = true
                    } label: {
                        Label(TubeFormatters.formatSpeed(playbackSpeed), systemImage: "speedometer")
                            .font(.subheadline.weight(.bold))
                            .monospacedDigit()
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(
                                Capsule().fill(playbackSpeed > 2.0 ? Color.red : Color.black.opacity(0.68))
                            )
                            .foregroundColor(.white)
                    }

                    // Collapse HUD
                    Button {
                        withAnimation(.easeInOut(duration: 0.2)) {
                            showFullscreenHUD = false
                        }
                    } label: {
                        Image(systemName: "eye.slash.fill")
                            .font(.subheadline)
                            .padding(8)
                            .background(Circle().fill(Color.black.opacity(0.68)))
                            .foregroundColor(.white)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 12)
                .transition(.opacity)
            } else {
                HStack {
                    Spacer()
                    Button {
                        withAnimation(.easeInOut(duration: 0.2)) {
                            showFullscreenHUD = true
                        }
                    } label: {
                        Image(systemName: "slider.horizontal.3")
                            .font(.subheadline.weight(.bold))
                            .padding(10)
                            .background(Circle().fill(Color.black.opacity(0.55)))
                            .foregroundColor(.white)
                    }
                    .padding(16)
                }
            }
        }
    }

    // MARK: - Primary Flip / Mirror + Speed + Fullscreen Controls Bar
    private func primaryControlBar(l10n: L10n) -> some View {
        HStack(spacing: 10) {
            // Flip / Mirror Button (قلب أفقي)
            Button(action: toggleMirror) {
                HStack(spacing: 8) {
                    Image(systemName: isMirrored
                          ? "arrow.left.and.right.righttriangle.left.righttriangle.right.fill"
                          : "arrow.left.and.right.righttriangle.left.righttriangle.right")
                        .font(.body.weight(.bold))
                    VStack(alignment: .leading, spacing: 1) {
                        Text(l10n.flipTitle)
                            .font(.subheadline.weight(.bold))
                            .lineLimit(1)
                        Text(isMirrored ? l10n.flipButtonActive : l10n.flipButtonSubtitle)
                            .font(.caption2)
                            .opacity(0.85)
                            .lineLimit(1)
                    }
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 10)
                .padding(.horizontal, 10)
                .background(
                    RoundedRectangle(cornerRadius: 12)
                        .fill(isMirrored ? Color.red : Color.secondary.opacity(0.18))
                )
                .foregroundColor(isMirrored ? .white : .primary)
            }

            // Playback Speed Button (0.25x - 4.0x)
            Button {
                showSpeedSheet = true
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "speedometer")
                        .font(.body.weight(.bold))
                    VStack(alignment: .leading, spacing: 1) {
                        Text(TubeFormatters.formatSpeed(playbackSpeed))
                            .font(.subheadline.weight(.bold))
                            .monospacedDigit()
                            .lineLimit(1)
                        Text(l10n.speedTitle)
                            .font(.caption2)
                            .opacity(0.85)
                            .lineLimit(1)
                    }
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 10)
                .padding(.horizontal, 10)
                .background(
                    RoundedRectangle(cornerRadius: 12)
                        .fill(playbackSpeed > 2.0 ? Color.red : Color.secondary.opacity(0.18))
                )
                .foregroundColor(playbackSpeed > 2.0 ? .white : .primary)
            }

            // Custom Fullscreen Button
            Button(action: toggleFullscreen) {
                VStack(spacing: 3) {
                    Image(systemName: "arrow.up.left.and.arrow.down.right")
                        .font(.body.weight(.bold))
                    Text(l10n.fullscreen)
                        .font(.caption2.weight(.semibold))
                        .lineLimit(1)
                }
                .frame(minWidth: 68)
                .padding(.vertical, 10)
                .padding(.horizontal, 8)
                .background(
                    RoundedRectangle(cornerRadius: 12)
                        .fill(Color.secondary.opacity(0.18))
                )
                .foregroundColor(.primary)
            }
        }
    }

    private var playerSurface: some View {
        YouTubePlayerView(
            videoID: currentVideo.id,
            isMirrored: isMirrored,
            playbackSpeed: playbackSpeed,
            reloadToken: reloadToken,
            bridge: playerBridge
        )
    }

    private func statusChip(text: String, icon: String, color: Color) -> some View {
        HStack(spacing: 4) {
            Image(systemName: icon)
            Text(text)
                .monospacedDigit()
        }
        .font(.caption2.weight(.bold))
        .foregroundColor(.white)
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(Capsule().fill(color))
    }

    // MARK: - Actions
    private func toggleMirror() {
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        withAnimation(.easeInOut(duration: 0.15)) {
            isMirrored.toggle()
        }
        if settings.rememberMirrorPerVideo {
            library.setMirrored(isMirrored, for: currentVideo.id)
        }
    }

    private func toggleFullscreen() {
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        withAnimation(.easeInOut(duration: 0.2)) {
            isFullscreen.toggle()
            showFullscreenHUD = true
        }
        if isFullscreen {
            OrientationManager.request(.landscape)
        } else {
            OrientationManager.request(.portrait)
        }
    }

    private func configureState(for video: VideoItem) {
        playbackSpeed = settings.defaultPlaybackSpeed
        if settings.rememberMirrorPerVideo && library.isMirrored(videoID: video.id) {
            isMirrored = true
        } else {
            isMirrored = settings.defaultMirrored
        }
    }

    private func switchVideo(to video: VideoItem) {
        currentVideo = video
        showFullDescription = false
        configureState(for: video)
        library.recordWatch(video)
        Task {
            await enrichCurrentVideoIfNeeded(video)
            await loadRelated(for: video)
        }
    }

    private func metaLine(l10n: L10n) -> String {
        var parts: [String] = []
        if let views = TubeFormatters.formatCompactCount(currentVideo.viewCount, isArabic: l10n.isArabic) {
            parts.append("\(views) \(l10n.viewsWord)")
        }
        if let likes = TubeFormatters.formatCompactCount(currentVideo.likeCount, isArabic: l10n.isArabic) {
            parts.append("\(likes) \(l10n.likesWord)")
        }
        if let date = TubeFormatters.formatRelativeDate(currentVideo.publishedAt, isArabic: l10n.isArabic) {
            parts.append(date)
        }
        return parts.joined(separator: " • ")
    }

    @MainActor
    private func enrichCurrentVideoIfNeeded(_ video: VideoItem) async {
        guard settings.hasAPIKey, video.durationISO == nil else { return }
        if let detailed = try? await api.fetchVideoDetails(apiKey: settings.apiKey, id: video.id) {
            if currentVideo.id == detailed.id {
                currentVideo = detailed
                library.recordWatch(detailed)
            }
        }
    }

    @MainActor
    private func loadRelated(for video: VideoItem) async {
        guard settings.hasAPIKey else {
            relatedVideos = []
            return
        }
        isLoadingRelated = true
        if let items = try? await api.fetchRelatedVideos(
            apiKey: settings.apiKey,
            for: video,
            regionCode: settings.regionCode
        ) {
            if currentVideo.id == video.id {
                relatedVideos = items
            }
        }
        isLoadingRelated = false
    }
}
