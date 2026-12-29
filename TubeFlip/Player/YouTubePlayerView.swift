import AVFoundation
import SwiftUI
import WebKit

final class PlayerCommandBridge: ObservableObject {
    fileprivate weak var webView: WKWebView?

    func seek(by seconds: Int) {
        webView?.evaluateJavaScript(YouTubePlayerScripts.seekByJS(seconds), completionHandler: nil)
    }

    func togglePlayPause() {
        webView?.evaluateJavaScript(YouTubePlayerScripts.togglePlayPauseJS(), completionHandler: nil)
    }
}

struct YouTubePlayerView: UIViewRepresentable {
    let videoID: String
    let isMirrored: Bool
    let playbackSpeed: Double
    let reloadToken: UUID
    let bridge: PlayerCommandBridge

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    func makeUIView(context: Context) -> WKWebView {
        configureAudioSession()

        let contentController = WKUserContentController()
        let userScript = WKUserScript(
            source: YouTubePlayerScripts.controllerScript,
            injectionTime: .atDocumentEnd,
            forMainFrameOnly: true
        )
        contentController.addUserScript(userScript)

        let config = WKWebViewConfiguration()
        config.userContentController = contentController
        config.allowsInlineMediaPlayback = true
        config.allowsPictureInPictureMediaPlayback = true
        config.mediaTypesRequiringUserActionForPlayback = []

        let preferences = WKWebpagePreferences()
        preferences.allowsContentJavaScript = true
        config.defaultWebpagePreferences = preferences

        let webView = WKWebView(frame: .zero, configuration: config)
        webView.navigationDelegate = context.coordinator
        webView.scrollView.isScrollEnabled = false
        webView.scrollView.bounces = false
        webView.isOpaque = false
        webView.backgroundColor = .black
        webView.scrollView.backgroundColor = .black

        bridge.webView = webView
        loadEmbed(in: webView, coordinator: context.coordinator)
        return webView
    }

    func updateUIView(_ webView: WKWebView, context: Context) {
        context.coordinator.parent = self
        bridge.webView = webView

        if context.coordinator.loadedVideoID != videoID || context.coordinator.loadedToken != reloadToken {
            loadEmbed(in: webView, coordinator: context.coordinator)
        } else {
            applyPlayerState(in: webView)
        }
    }

    private func loadEmbed(in webView: WKWebView, coordinator: Coordinator) {
        coordinator.loadedVideoID = videoID
        coordinator.loadedToken = reloadToken

        var components = URLComponents(string: "https://www.youtube.com/embed/\(videoID)")!
        components.queryItems = [
            URLQueryItem(name: "playsinline", value: "1"),
            URLQueryItem(name: "enablejsapi", value: "1"),
            URLQueryItem(name: "rel", value: "0"),
            URLQueryItem(name: "modestbranding", value: "1"),
            URLQueryItem(name: "iv_load_policy", value: "3"),
            URLQueryItem(name: "fs", value: "0"),
            URLQueryItem(name: "origin", value: "https://www.youtube.com")
        ]

        guard let url = components.url else { return }
        var request = URLRequest(url: url)
        request.setValue("https://www.youtube.com", forHTTPHeaderField: "Referer")
        webView.load(request)
    }

    fileprivate func applyPlayerState(in webView: WKWebView) {
        let js = "\(YouTubePlayerScripts.setMirroredJS(isMirrored)) \(YouTubePlayerScripts.setSpeedJS(playbackSpeed))"
        webView.evaluateJavaScript(js, completionHandler: nil)
    }

    private func configureAudioSession() {
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.playback, mode: .moviePlayback, options: [.allowAirPlay])
        try? session.setActive(true)
    }

    final class Coordinator: NSObject, WKNavigationDelegate {
        var parent: YouTubePlayerView
        var loadedVideoID: String?
        var loadedToken: UUID?

        init(_ parent: YouTubePlayerView) {
            self.parent = parent
        }

        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            // Re-apply mirror & speed state after page finish and shortly after player boot
            parent.applyPlayerState(in: webView)
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) { [weak self, weak webView] in
                guard let self, let webView else { return }
                self.parent.applyPlayerState(in: webView)
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) { [weak self, weak webView] in
                guard let self, let webView else { return }
                self.parent.applyPlayerState(in: webView)
            }
        }
    }
}
