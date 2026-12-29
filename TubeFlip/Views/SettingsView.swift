import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var settings: AppSettings
    @EnvironmentObject private var library: LocalLibraryStore

    @State private var apiKeyDraft = ""
    @State private var revealKey = false
    @State private var showSpeedSheet = false
    @State private var savedToast = false

    var body: some View {
        let l10n = settings.l10n

        NavigationStack {
            Form {
                // MARK: - YouTube Data API v3
                Section {
                    HStack {
                        Group {
                            if revealKey {
                                TextField(l10n.apiKeyPlaceholder, text: $apiKeyDraft)
                            } else {
                                SecureField(l10n.apiKeyPlaceholder, text: $apiKeyDraft)
                            }
                        }
                        .autocapitalization(.none)
                        .disableAutocorrection(true)

                        Button {
                            revealKey.toggle()
                        } label: {
                            Image(systemName: revealKey ? "eye.slash" : "eye")
                                .foregroundColor(.secondary)
                        }
                        .buttonStyle(.borderless)
                    }

                    HStack {
                        Button(l10n.save) {
                            settings.apiKey = apiKeyDraft
                            settings.isUsingBuildTimeKey = false
                            savedToast = true
                            DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
                                savedToast = false
                            }
                        }
                        .font(.subheadline.weight(.semibold))
                        .foregroundColor(.red)

                        Spacer()

                        if settings.hasAPIKey {
                            Button(l10n.clearAPIKey, role: .destructive) {
                                settings.clearAPIKey()
                                apiKeyDraft = ""
                            }
                            .font(.subheadline)
                        }
                    }

                    HStack(spacing: 8) {
                        Image(systemName: settings.hasAPIKey ? "checkmark.seal.fill" : "exclamationmark.circle")
                            .foregroundColor(settings.hasAPIKey ? .green : .orange)
                        Text(
                            settings.hasAPIKey
                            ? (settings.isUsingBuildTimeKey ? l10n.apiKeyBuildBadge : l10n.apiKeySavedBadge)
                            : l10n.apiKeyNotSet
                        )
                        .font(.caption)
                        .foregroundColor(.secondary)
                    }

                    if let consoleURL = URL(string: "https://console.cloud.google.com/apis/library/youtube.googleapis.com") {
                        Link(destination: consoleURL) {
                            Label(l10n.openCloudConsole, systemImage: "safari")
                                .font(.subheadline)
                        }
                    }
                } header: {
                    Text(l10n.apiSection)
                } footer: {
                    Text(l10n.apiKeyGuide)
                }

                // MARK: - Player Defaults
                Section(l10n.playerSection) {
                    Button {
                        showSpeedSheet = true
                    } label: {
                        HStack {
                            Label(l10n.defaultSpeedLabel, systemImage: "speedometer")
                                .foregroundColor(.primary)
                            Spacer()
                            Text(TubeFormatters.formatSpeed(settings.defaultPlaybackSpeed))
                                .font(.subheadline.weight(.semibold))
                                .monospacedDigit()
                                .foregroundColor(settings.defaultPlaybackSpeed > 2.0 ? .red : .secondary)
                        }
                    }

                    Toggle(isOn: $settings.rememberMirrorPerVideo) {
                        Label(l10n.rememberMirrorLabel, systemImage: "arrow.left.and.right.square")
                    }

                    Toggle(isOn: $settings.defaultMirrored) {
                        Label(l10n.defaultMirrorLabel, systemImage: "arrow.left.and.right.righttriangle.left.righttriangle.right")
                    }
                }

                // MARK: - Language, Appearance & Region
                Section(l10n.generalSection) {
                    Picker(l10n.languageLabel, selection: $settings.language) {
                        ForEach(AppLanguage.allCases) { lang in
                            Text(lang.displayName(in: settings.language.isArabic)).tag(lang)
                        }
                    }

                    Picker(l10n.appearanceLabel, selection: $settings.appearance) {
                        ForEach(AppAppearance.allCases) { mode in
                            Text(mode.displayName(isArabic: settings.language.isArabic)).tag(mode)
                        }
                    }

                    Picker(l10n.regionLabel, selection: $settings.regionCode) {
                        ForEach(AppSettings.supportedRegions, id: \.code) { region in
                            Text(settings.language.isArabic ? region.ar : region.en).tag(region.code)
                        }
                    }
                }

                // MARK: - Data Management
                Section(l10n.dataSection) {
                    Button(role: .destructive) {
                        library.clearSearchHistory()
                    } label: {
                        Label(l10n.clearSearchHistory, systemImage: "magnifyingglass.circle")
                    }

                    Button(role: .destructive) {
                        library.clearHistory()
                    } label: {
                        Label(l10n.clearWatchHistory, systemImage: "clock.arrow.circlepath")
                    }
                }

                // MARK: - About
                Section(l10n.aboutSection) {
                    HStack {
                        Text(l10n.versionLabel)
                        Spacer()
                        Text(appVersion)
                            .foregroundColor(.secondary)
                    }
                    Text(l10n.openSourceNote)
                        .font(.footnote)
                        .foregroundColor(.secondary)
                }
            }
            .navigationTitle(l10n.tabSettings)
            .onAppear {
                apiKeyDraft = settings.apiKey
            }
            .sheet(isPresented: $showSpeedSheet) {
                PlaybackSpeedSheet(speed: $settings.defaultPlaybackSpeed, l10n: l10n)
                    .environment(\.layoutDirection, settings.language.layoutDirection)
                    .environment(\.locale, settings.language.locale)
                    .preferredColorScheme(settings.appearance.colorScheme)
                    .presentationDetents([.medium, .large])
            }
            .overlay(alignment: .bottom) {
                if savedToast {
                    Text(l10n.apiKeySavedBadge)
                        .font(.footnote.weight(.semibold))
                        .foregroundColor(.white)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 10)
                        .background(Capsule().fill(Color.green.opacity(0.9)))
                        .padding(.bottom, 20)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
            .animation(.easeInOut(duration: 0.2), value: savedToast)
        }
    }

    private var appVersion: String {
        let short = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0.0"
        let build = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "1"
        return "\(short) (\(build))"
    }
}
