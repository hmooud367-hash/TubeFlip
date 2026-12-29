import Foundation
import SwiftUI

@MainActor
final class AppSettings: ObservableObject {
    private static let apiKeyAccount = "youtube_data_api_v3_key"

    @Published var apiKey: String {
        didSet {
            let trimmed = apiKey.trimmingCharacters(in: .whitespacesAndNewlines)
            if trimmed.isEmpty {
                KeychainHelper.delete(for: Self.apiKeyAccount)
            } else {
                KeychainHelper.save(trimmed, for: Self.apiKeyAccount)
            }
        }
    }

    @Published var language: AppLanguage {
        didSet { UserDefaults.standard.set(language.rawValue, forKey: Keys.language) }
    }

    @Published var appearance: AppAppearance {
        didSet { UserDefaults.standard.set(appearance.rawValue, forKey: Keys.appearance) }
    }

    @Published var regionCode: String {
        didSet { UserDefaults.standard.set(regionCode, forKey: Keys.regionCode) }
    }

    @Published var defaultPlaybackSpeed: Double {
        didSet { UserDefaults.standard.set(defaultPlaybackSpeed, forKey: Keys.defaultPlaybackSpeed) }
    }

    @Published var defaultMirrored: Bool {
        didSet { UserDefaults.standard.set(defaultMirrored, forKey: Keys.defaultMirrored) }
    }

    @Published var rememberMirrorPerVideo: Bool {
        didSet { UserDefaults.standard.set(rememberMirrorPerVideo, forKey: Keys.rememberMirrorPerVideo) }
    }

    @Published var isUsingBuildTimeKey: Bool = false

    private enum Keys {
        static let language = "tubeflip.language"
        static let appearance = "tubeflip.appearance"
        static let regionCode = "tubeflip.regionCode"
        static let defaultPlaybackSpeed = "tubeflip.defaultPlaybackSpeed"
        static let defaultMirrored = "tubeflip.defaultMirrored"
        static let rememberMirrorPerVideo = "tubeflip.rememberMirrorPerVideo"
    }

    static let supportedRegions: [(code: String, ar: String, en: String)] = [
        ("SA", "السعودية (SA)", "Saudi Arabia (SA)"),
        ("AE", "الإمارات (AE)", "UAE (AE)"),
        ("KW", "الكويت (KW)", "Kuwait (KW)"),
        ("EG", "مصر (EG)", "Egypt (EG)"),
        ("QA", "قطر (QA)", "Qatar (QA)"),
        ("BH", "البحرين (BH)", "Bahrain (BH)"),
        ("OM", "عُمان (OM)", "Oman (OM)"),
        ("JO", "الأردن (JO)", "Jordan (JO)"),
        ("MA", "المغرب (MA)", "Morocco (MA)"),
        ("US", "أمريكا (US)", "United States (US)"),
        ("GB", "بريطانيا (GB)", "United Kingdom (GB)")
    ]

    init() {
        let defaults = UserDefaults.standard

        let savedLang = defaults.string(forKey: Keys.language).flatMap(AppLanguage.init(rawValue:)) ?? .arabic
        self.language = savedLang

        let savedAppearance = defaults.string(forKey: Keys.appearance).flatMap(AppAppearance.init(rawValue:)) ?? .dark
        self.appearance = savedAppearance

        self.regionCode = defaults.string(forKey: Keys.regionCode) ?? "SA"

        let savedSpeed = defaults.double(forKey: Keys.defaultPlaybackSpeed)
        self.defaultPlaybackSpeed = savedSpeed >= 0.25 ? min(savedSpeed, 4.0) : 1.0

        self.defaultMirrored = defaults.bool(forKey: Keys.defaultMirrored)

        if defaults.object(forKey: Keys.rememberMirrorPerVideo) == nil {
            self.rememberMirrorPerVideo = true
        } else {
            self.rememberMirrorPerVideo = defaults.bool(forKey: Keys.rememberMirrorPerVideo)
        }

        if let keychainKey = KeychainHelper.load(for: Self.apiKeyAccount), !keychainKey.isEmpty {
            self.apiKey = keychainKey
            self.isUsingBuildTimeKey = false
        } else if let plistKey = Bundle.main.object(forInfoDictionaryKey: "YOUTUBE_API_KEY") as? String,
                  !plistKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
                  !plistKey.contains("$(YOUTUBE_API_KEY)") {
            self.apiKey = plistKey.trimmingCharacters(in: .whitespacesAndNewlines)
            self.isUsingBuildTimeKey = true
        } else {
            self.apiKey = ""
            self.isUsingBuildTimeKey = false
        }
    }

    var l10n: L10n {
        L10n(isArabic: language.isArabic)
    }

    var hasAPIKey: Bool {
        !apiKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    func clearAPIKey() {
        apiKey = ""
        isUsingBuildTimeKey = false
        KeychainHelper.delete(for: Self.apiKeyAccount)
    }
}
