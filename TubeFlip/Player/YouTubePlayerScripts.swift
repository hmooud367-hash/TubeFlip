import Foundation

enum YouTubePlayerScripts {
    /// Main-frame user script injected into YouTube's embed document.
    /// Directly controls the HTML5 <video> element to enable:
    /// 1) Horizontal flip / mirror (CSS scaleX(-1) ONLY on <video>, keeping controls/captions readable)
    /// 2) Playback speed from 0.25x up to 4.0x (bypassing YouTube's built-in 2.0x UI limit)
    static let controllerScript = #"""
    (function () {
      if (window.__TubeFlip) return;

      const state = {
        mirrored: false,
        speed: 1.0,
        observer: null,
        watchdog: null
      };

      const MIRROR_STYLE_ID = 'tubeflip-mirror-style';
      const MIRROR_CSS = `
        video,
        .html5-video-player video,
        .html5-main-video {
          transform: scaleX(-1) !important;
          -webkit-transform: scaleX(-1) !important;
          transform-origin: center center !important;
          -webkit-transform-origin: center center !important;
        }
        .ytp-caption-window-container,
        .ytp-chrome-bottom,
        .ytp-chrome-top {
          transform: none !important;
          -webkit-transform: none !important;
        }
      `;

      function ensureMirrorStyle() {
        const head = document.head || document.documentElement;
        if (!head) return;

        let styleEl = document.getElementById(MIRROR_STYLE_ID);
        if (state.mirrored) {
          if (!styleEl) {
            styleEl = document.createElement('style');
            styleEl.id = MIRROR_STYLE_ID;
            styleEl.type = 'text/css';
            styleEl.appendChild(document.createTextNode(MIRROR_CSS));
            head.appendChild(styleEl);
          }
          document.documentElement.setAttribute('data-tubeflip-mirrored', 'true');
        } else {
          if (styleEl && styleEl.parentNode) {
            styleEl.parentNode.removeChild(styleEl);
          }
          document.documentElement.setAttribute('data-tubeflip-mirrored', 'false');
        }
      }

      function getVideos() {
        return Array.prototype.slice.call(document.querySelectorAll('video'));
      }

      function applySpeedToVideo(video) {
        if (!video) return;
        try {
          video.preservesPitch = true;
          video.webkitPreservesPitch = true;
          video.mozPreservesPitch = true;
          if (Math.abs(video.defaultPlaybackRate - state.speed) > 0.01) {
            video.defaultPlaybackRate = state.speed;
          }
          if (Math.abs(video.playbackRate - state.speed) > 0.01) {
            video.playbackRate = state.speed;
          }
        } catch (err) {}
      }

      function bindVideoListeners(video) {
        if (!video || video.__tubeflipBound) return;
        video.__tubeflipBound = true;

        const enforce = function () {
          applySpeedToVideo(video);
          ensureMirrorStyle();
        };

        video.addEventListener('ratechange', function () {
          if (Math.abs(video.playbackRate - state.speed) > 0.01) {
            applySpeedToVideo(video);
          }
        });
        video.addEventListener('loadedmetadata', enforce);
        video.addEventListener('playing', enforce);
        video.addEventListener('play', enforce);

        enforce();
      }

      function applyAll() {
        ensureMirrorStyle();
        const videos = getVideos();
        for (let i = 0; i < videos.length; i++) {
          bindVideoListeners(videos[i]);
          applySpeedToVideo(videos[i]);
        }
      }

      function startWatchers() {
        if (!state.observer && document.documentElement) {
          state.observer = new MutationObserver(function () {
            applyAll();
          });
          state.observer.observe(document.documentElement, {
            childList: true,
            subtree: true
          });
        }
        if (!state.watchdog) {
          state.watchdog = setInterval(applyAll, 700);
        }
      }

      window.__TubeFlip = {
        setMirrored: function (mirrored) {
          state.mirrored = Boolean(mirrored);
          ensureMirrorStyle();
          return state.mirrored;
        },
        setSpeed: function (rate) {
          const parsed = Number(rate);
          if (!Number.isFinite(parsed)) return state.speed;
          state.speed = Math.min(4.0, Math.max(0.25, parsed));
          applyAll();
          return state.speed;
        },
        seekBy: function (deltaSeconds) {
          const videos = getVideos();
          if (videos.length > 0) {
            const v = videos[0];
            v.currentTime = Math.max(0, (v.currentTime || 0) + Number(deltaSeconds || 0));
          }
        },
        togglePlayPause: function () {
          const videos = getVideos();
          if (videos.length > 0) {
            const v = videos[0];
            if (v.paused) {
              v.play().catch(function () {});
            } else {
              v.pause();
            }
          }
        },
        getStatus: function () {
          const v = getVideos()[0];
          return {
            mirrored: state.mirrored,
            targetSpeed: state.speed,
            actualSpeed: v ? v.playbackRate : null,
            hasVideo: Boolean(v)
          };
        }
      };

      // Clean dark background inside embed container
      const baseStyle = document.createElement('style');
      baseStyle.textContent = 'html, body { background: #000 !important; margin: 0 !important; padding: 0 !important; overflow: hidden !important; }';
      (document.head || document.documentElement).appendChild(baseStyle);

      applyAll();
      startWatchers();
    })();
    """#

    static func setMirroredJS(_ mirrored: Bool) -> String {
        "window.__TubeFlip && window.__TubeFlip.setMirrored(\(mirrored ? "true" : "false"));"
    }

    static func setSpeedJS(_ speed: Double) -> String {
        let clamped = min(4.0, max(0.25, speed))
        return String(format: "window.__TubeFlip && window.__TubeFlip.setSpeed(%.2f);", clamped)
    }

    static func seekByJS(_ seconds: Int) -> String {
        "window.__TubeFlip && window.__TubeFlip.seekBy(\(seconds));"
    }

    static func togglePlayPauseJS() -> String {
        "window.__TubeFlip && window.__TubeFlip.togglePlayPause();"
    }
}
