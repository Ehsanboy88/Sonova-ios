import SwiftUI

struct SettingsView: View {
    @Environment(LibraryStore.self) private var library
    @Environment(DownloadManager.self) private var downloads
    @Environment(\.sonovaColors) private var colors
    @State private var cacheClearedNotice = false

    var body: some View {
        let l = L10n(lang: library.language)
        Form {
            // Language
            Section(l.language) {
                Picker(l.language, selection: Bindable(library).language) {
                    ForEach(AppLanguage.allCases) { lang in
                        Text(lang.displayName).tag(lang)
                    }
                }
                .pickerStyle(.segmented)
            }
            .listRowBackground(colors.surface.opacity(colors.isDark ? 0.52 : 0.72))

            // Appearance & 6 Sonova Palettes
            Section(l.appearance) {
                Picker(l.isFa ? "حالت" : "Mode", selection: Bindable(library).themeMode) {
                    ForEach(ThemeMode.allCases) { m in
                        Text(m.label(library.language)).tag(m)
                    }
                }
                .pickerStyle(.segmented)

                ForEach(ThemePalette.allCases) { pal in
                    Button {
                        library.palette = pal
                    } label: {
                        HStack(spacing: 12) {
                            HStack(spacing: 3) {
                                ForEach(Array(SonovaPaletteColors.swatches(for: pal).enumerated()), id: \.offset) { _, c in
                                    Circle().fill(c).frame(width: 14, height: 14)
                                }
                            }
                            Text(pal.displayName).foregroundStyle(colors.onSurface)
                            Spacer()
                            if library.palette == pal {
                                Image(systemName: "checkmark.circle.fill").foregroundStyle(colors.primary)
                            }
                        }
                    }
                }
            }
            .listRowBackground(colors.surface.opacity(colors.isDark ? 0.52 : 0.72))

            // Playback & Downloads
            Section(l.isFa ? "پخش و دانلود" : "Playback & Downloads") {
                Picker(l.audioQuality, selection: Bindable(library).qualityCap) {
                    ForEach(AudioQualityCap.allCases) { q in
                        Text(q.label).tag(q)
                    }
                }
                Toggle(l.offlineMode, isOn: Bindable(library).offlineMode)
                Picker(l.equalizer, selection: Bindable(library).eqPreset) {
                    ForEach(EQPreset.allCases) { preset in
                        Text(preset.displayName).tag(preset)
                    }
                }
                .onChange(of: library.eqPreset) { _, newVal in
                    PlayerEngine.shared.applyEQ(newVal)
                }
            }
            .listRowBackground(colors.surface.opacity(colors.isDark ? 0.52 : 0.72))

            // Storage & Data
            Section(l.storage) {
                let bytes = downloads.totalDiskBytes()
                LabeledContent(l.downloads, value: ByteCountFormatter.string(fromByteCount: bytes, countStyle: .file))
                Button(l.clearCache) {
                    Task {
                        await library.clearCaches()
                        cacheClearedNotice = true
                    }
                }
                Button(l.isFa ? "پاک کردن تاریخچه" : "Clear History", role: .destructive) {
                    library.clearHistory()
                }
                if cacheClearedNotice {
                    Text(l.isFa ? "کش پاک شد ✓" : "Cache cleared ✓").font(.caption).foregroundStyle(colors.primary)
                }
            }
            .listRowBackground(colors.surface.opacity(colors.isDark ? 0.52 : 0.72))

            // About
            Section(l.isFa ? "درباره Sonova iOS" : "About") {
                LabeledContent("Version", value: "1.0.38 (iOS SwiftUI)")
                Text(l.isFa
                     ? "ساخته‌شده بر اساس ایده Sonova / Unstream با SwiftUI بومی آیفون. دانلود آفلاین از استریم‌های مستقیم بدون DRM انجام می‌شود و بدون نیاز به اکانت کار می‌کند."
                     : "Native SwiftUI iOS edition inspired by Sonova / Unstream. No account or API keys required. Full offline downloads come from non-DRM public streams (JioSaavn, Audius, Piped) with catalog preview fallback; Python yt-dlp/FFmpeg binaries are omitted due to iOS sandbox rules.")
                    .font(.caption)
                    .foregroundStyle(colors.onSurfaceMuted)
            }
            .listRowBackground(colors.surface.opacity(colors.isDark ? 0.52 : 0.72))
        }
        .scrollContentBackground(.hidden)
        .background(SonovaAmbientBackground())
        .navigationTitle(l.settings)
        .navigationBarTitleDisplayMode(.inline)
        .safeAreaInset(edge: .bottom) { Color.clear.frame(height: 110) }
    }
}
