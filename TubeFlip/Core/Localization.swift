import Foundation
import SwiftUI

enum AppLanguage: String, CaseIterable, Identifiable {
    case arabic = "ar"
    case english = "en"
    case system = "system"

    var id: String { rawValue }

    var resolvedCode: String {
        switch self {
        case .arabic: return "ar"
        case .english: return "en"
        case .system:
            let preferred = Locale.preferredLanguages.first ?? "ar"
            return preferred.hasPrefix("en") ? "en" : "ar"
        }
    }

    var isArabic: Bool {
        resolvedCode == "ar"
    }

    var layoutDirection: LayoutDirection {
        isArabic ? .rightToLeft : .leftToRight
    }

    var locale: Locale {
        Locale(identifier: isArabic ? "ar_SA" : "en_US")
    }

    func displayName(in currentIsArabic: Bool) -> String {
        switch self {
        case .arabic: return "العربية"
        case .english: return "English"
        case .system: return currentIsArabic ? "لغة النظام" : "System Default"
        }
    }
}

enum AppAppearance: String, CaseIterable, Identifiable {
    case dark
    case light
    case system

    var id: String { rawValue }

    var colorScheme: ColorScheme? {
        switch self {
        case .dark: return .dark
        case .light: return .light
        case .system: return nil
        }
    }

    func displayName(isArabic: Bool) -> String {
        switch self {
        case .dark: return isArabic ? "داكن" : "Dark"
        case .light: return isArabic ? "فاتح" : "Light"
        case .system: return isArabic ? "تلقائي (النظام)" : "System"
        }
    }
}

struct L10n {
    let isArabic: Bool

    // MARK: - Tabs
    var tabHome: String { isArabic ? "الرئيسية" : "Home" }
    var tabSearch: String { isArabic ? "بحث" : "Search" }
    var tabLibrary: String { isArabic ? "المكتبة" : "Library" }
    var tabSettings: String { isArabic ? "الإعدادات" : "Settings" }

    // MARK: - Common
    var appName: String { "TubeFlip" }
    var cancel: String { isArabic ? "إلغاء" : "Cancel" }
    var save: String { isArabic ? "حفظ" : "Save" }
    var saved: String { isArabic ? "محفوظ" : "Saved" }
    var done: String { isArabic ? "تم" : "Done" }
    var close: String { isArabic ? "إغلاق" : "Close" }
    var retry: String { isArabic ? "إعادة المحاولة" : "Retry" }
    var clear: String { isArabic ? "مسح" : "Clear" }
    var delete: String { isArabic ? "حذف" : "Delete" }
    var share: String { isArabic ? "مشاركة" : "Share" }
    var play: String { isArabic ? "تشغيل" : "Play" }
    var loadMore: String { isArabic ? "تحميل المزيد" : "Load more" }
    var loading: String { isArabic ? "جارٍ التحميل..." : "Loading..." }
    var ok: String { isArabic ? "حسناً" : "OK" }
    var reset: String { isArabic ? "إعادة ضبط" : "Reset" }

    // MARK: - Categories
    var catAll: String { isArabic ? "الرائج" : "Trending" }
    var catTech: String { isArabic ? "تقنية" : "Tech" }
    var catGaming: String { isArabic ? "ألعاب" : "Gaming" }
    var catSports: String { isArabic ? "رياضة" : "Sports" }
    var catMusic: String { isArabic ? "موسيقى" : "Music" }
    var catNews: String { isArabic ? "أخبار" : "News" }
    var catEducation: String { isArabic ? "تعليم" : "Education" }
    var catEntertainment: String { isArabic ? "ترفيه" : "Entertainment" }

    // MARK: - Player & Flip / Mirror
    var flipTitle: String { isArabic ? "قلب أفقي" : "Mirror" }
    var flipButtonActive: String { isArabic ? "مقلوب" : "Mirrored" }
    var flipButtonSubtitle: String { isArabic ? "Flip / Mirror" : "Horizontal Flip" }
    var speedTitle: String { isArabic ? "السرعة" : "Speed" }
    var speedSheetTitle: String { isArabic ? "سرعة التشغيل" : "Playback Speed" }
    var speedSheetNote: String {
        isArabic
        ? "يتجاوز هذا المشغل حد 2x في يوتيوب ويدعم سرعة حتى 4x عبر التحكم المباشر في عنصر الفيديو."
        : "This player bypasses YouTube's 2x cap and supports up to 4x speed directly on the HTML5 video element."
    }
    var fullscreen: String { isArabic ? "ملء الشاشة" : "Fullscreen" }
    var exitFullscreen: String { isArabic ? "خروج" : "Exit" }
    var fullscreenFlipNote: String {
        isArabic
        ? "استخدم زر ملء الشاشة هنا لإبقاء ميزة القلب الأفقي وسرعة التشغيل فوق 2x فعّالة."
        : "Use this fullscreen button to keep Mirror (Flip) and speeds above 2x active."
    }
    var openInYouTube: String { isArabic ? "فتح في YouTube" : "Open in YouTube" }
    var openInSafari: String { isArabic ? "فتح في Safari" : "Open in Safari" }
    var descriptionTitle: String { isArabic ? "الوصف" : "Description" }
    var showMore: String { isArabic ? "عرض المزيد" : "More" }
    var showLess: String { isArabic ? "عرض أقل" : "Less" }
    var relatedVideos: String { isArabic ? "فيديوهات مقترحة" : "Up next" }
    var reloadPlayer: String { isArabic ? "إعادة تحميل المشغل" : "Reload Player" }
    var mirrorRemembered: String { isArabic ? "تم حفظ وضع القلب لهذا الفيديو" : "Mirror state saved for this video" }
    var viewsWord: String { isArabic ? "مشاهدة" : "views" }
    var likesWord: String { isArabic ? "إعجاب" : "likes" }

    // MARK: - Quick Play & API Key Banner
    var quickPlayTitle: String { isArabic ? "تشغيل عبر رابط أو معرّف" : "Play by URL or ID" }
    var quickPlaySubtitle: String {
        isArabic
        ? "الصق رابط YouTube مباشرة لتجربة القلب الأفقي وسرعة 3x+ فوراً"
        : "Paste any YouTube link to test Mirror & 3x+ speed right away"
    }
    var quickPlayPlaceholder: String {
        isArabic ? "https://youtu.be/... أو معرّف الفيديو" : "https://youtu.be/... or video ID"
    }
    var invalidVideoURL: String {
        isArabic ? "الرجاء إدخال رابط أو معرّف فيديو YouTube صحيح." : "Please enter a valid YouTube URL or video ID."
    }
    var apiKeyMissingTitle: String {
        isArabic ? "أضف مفتاح YouTube Data API v3" : "Add YouTube Data API v3 Key"
    }
    var apiKeyMissingBody: String {
        isArabic
        ? "لعرض الفيديوهات الرائجة ونتائج البحث من واجهة يوتيوب الرسمية، أضف مفتاحك المجاني في الإعدادات. ويمكنك الآن أيضاً تشغيل أي رابط مباشرة."
        : "To browse trending videos and search via the official YouTube API, add your free key in Settings. You can also play any link right now."
    }
    var goToSettings: String { isArabic ? "فتح الإعدادات" : "Open Settings" }

    // MARK: - Search
    var searchPlaceholder: String { isArabic ? "ابحث في YouTube..." : "Search YouTube..." }
    var recentSearches: String { isArabic ? "عمليات البحث الأخيرة" : "Recent searches" }
    var noResultsTitle: String { isArabic ? "لا توجد نتائج" : "No results found" }
    var noResultsSubtitle: String {
        isArabic ? "جرّب كلمات بحث أخرى أو تحقق من الاتصال." : "Try different keywords or check your connection."
    }
    var searchEmptyTitle: String { isArabic ? "ابحث عن أي فيديو" : "Search any video" }
    var searchEmptySubtitle: String {
        isArabic ? "استخدم YouTube Data API الرسمي للعثور على القنوات والدروس والمقاطع." : "Use the official YouTube Data API to find videos, channels, and tutorials."
    }
    var sortRelevance: String { isArabic ? "الأكثر صلة" : "Relevance" }
    var sortDate: String { isArabic ? "الأحدث" : "Newest" }
    var sortViews: String { isArabic ? "الأكثر مشاهدة" : "Most viewed" }

    // MARK: - Library
    var favoritesTitle: String { isArabic ? "المحفوظة" : "Saved Videos" }
    var historyTitle: String { isArabic ? "سجل المشاهدة" : "Watch History" }
    var emptyFavorites: String { isArabic ? "لا توجد فيديوهات محفوظة بعد" : "No saved videos yet" }
    var emptyHistory: String { isArabic ? "سجل المشاهدة فارغ" : "Your watch history is empty" }
    var clearHistoryConfirm: String { isArabic ? "مسح السجل بالكامل؟" : "Clear all history?" }

    // MARK: - Settings
    var apiSection: String { isArabic ? "واجهة YouTube Data API v3" : "YouTube Data API v3" }
    var apiKeyLabel: String { isArabic ? "مفتاح API" : "API Key" }
    var apiKeyPlaceholder: String { "AIzaSy..." }
    var apiKeySavedBadge: String { isArabic ? "المفتاح محفوظ بأمان في Keychain" : "Key stored securely in Keychain" }
    var apiKeyBuildBadge: String { isArabic ? "مُضمّن من إعدادات البناء (GitHub Secret)" : "Provided by build configuration" }
    var apiKeyNotSet: String { isArabic ? "غير مضاف" : "Not configured" }
    var apiKeyGuide: String {
        isArabic
        ? "للحصول على مفتاح مجاني: افتح Google Cloud Console، أنشئ مشروعاً، فعّل YouTube Data API v3، ثم أنشئ API Key من Credentials."
        : "To get a free key: open Google Cloud Console, create a project, enable YouTube Data API v3, then create an API key under Credentials."
    }
    var openCloudConsole: String { isArabic ? "فتح Google Cloud Console" : "Open Google Cloud Console" }
    var clearAPIKey: String { isArabic ? "حذف المفتاح" : "Remove Key" }

    var generalSection: String { isArabic ? "المظهر واللغة" : "Appearance & Language" }
    var languageLabel: String { isArabic ? "اللغة" : "Language" }
    var appearanceLabel: String { isArabic ? "المظهر" : "Appearance" }
    var regionLabel: String { isArabic ? "المنطقة (المحتوى الرائج)" : "Content Region" }

    var playerSection: String { isArabic ? "إعدادات المشغل" : "Player Defaults" }
    var defaultSpeedLabel: String { isArabic ? "السرعة الافتراضية" : "Default Speed" }
    var rememberMirrorLabel: String { isArabic ? "تذكّر وضع القلب لكل فيديو" : "Remember Mirror per video" }
    var defaultMirrorLabel: String { isArabic ? "تفعيل القلب الأفقي تلقائياً" : "Mirror videos by default" }

    var dataSection: String { isArabic ? "البيانات" : "Data" }
    var clearSearchHistory: String { isArabic ? "مسح سجل البحث" : "Clear Search History" }
    var clearWatchHistory: String { isArabic ? "مسح سجل المشاهدة" : "Clear Watch History" }

    var aboutSection: String { isArabic ? "حول التطبيق" : "About" }
    var openSourceNote: String {
        isArabic
        ? "TubeFlip مشروع مفتوح المصدر برخصة MIT، مبني بـ Swift وSwiftUI لـ iOS."
        : "TubeFlip is an open-source MIT project built with Swift & SwiftUI for iOS."
    }
    var versionLabel: String { isArabic ? "الإصدار" : "Version" }
}
