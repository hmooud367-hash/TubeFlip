import SwiftUI

enum MainTab: Hashable {
    case home
    case search
    case library
    case settings
}

struct RootTabView: View {
    @EnvironmentObject private var settings: AppSettings
    @EnvironmentObject private var library: LocalLibraryStore

    @State private var selectedTab: MainTab = .home
    @State private var activeVideo: VideoItem?
    @State private var showQuickPlay = false

    var body: some View {
        let l10n = settings.l10n

        TabView(selection: $selectedTab) {
            HomeView(
                onSelectVideo: { activeVideo = $0 },
                onOpenSettings: { selectedTab = .settings },
                onOpenQuickPlay: { showQuickPlay = true }
            )
            .tabItem {
                Label(l10n.tabHome, systemImage: "house.fill")
            }
            .tag(MainTab.home)

            SearchView(
                onSelectVideo: { activeVideo = $0 },
                onOpenSettings: { selectedTab = .settings },
                onOpenQuickPlay: { showQuickPlay = true }
            )
            .tabItem {
                Label(l10n.tabSearch, systemImage: "magnifyingglass")
            }
            .tag(MainTab.search)

            LibraryView(
                onSelectVideo: { activeVideo = $0 },
                onOpenQuickPlay: { showQuickPlay = true }
            )
            .tabItem {
                Label(l10n.tabLibrary, systemImage: "play.square.stack.fill")
            }
            .tag(MainTab.library)

            SettingsView()
                .tabItem {
                    Label(l10n.tabSettings, systemImage: "gearshape.fill")
                }
                .tag(MainTab.settings)
        }
        .tint(.red)
        .fullScreenCover(item: $activeVideo) { video in
            WatchView(initialVideo: video)
                .environmentObject(settings)
                .environmentObject(library)
                .environment(\.layoutDirection, settings.language.layoutDirection)
                .environment(\.locale, settings.language.locale)
                .preferredColorScheme(settings.appearance.colorScheme)
        }
        .sheet(isPresented: $showQuickPlay) {
            QuickPlaySheet { video in
                activeVideo = video
            }
            .environmentObject(settings)
            .environment(\.layoutDirection, settings.language.layoutDirection)
            .environment(\.locale, settings.language.locale)
            .preferredColorScheme(settings.appearance.colorScheme)
        }
    }
}
