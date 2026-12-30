import SwiftUI

// Exact hex seeds ported from sudoRmMyLife/sonova Theme.kt
struct SonovaPaletteColors {
    let primary: Color
    let secondary: Color
    let tertiary: Color
    let background: Color
    let surface: Color
    let surfaceElevated: Color
    let onSurface: Color
    let onSurfaceMuted: Color
    let isDark: Bool

    var glassTint: Color {
        isDark ? surfaceElevated.opacity(0.32) : Color.white.opacity(0.45)
    }

    var glassBorderTop: Color {
        isDark ? Color.white.opacity(0.24) : Color.white.opacity(0.85)
    }

    var glassBorderBottom: Color {
        isDark ? primary.opacity(0.22) : primary.opacity(0.18)
    }

    static func resolve(palette: ThemePalette, mode: ThemeMode, systemScheme: ColorScheme) -> SonovaPaletteColors {
        let wantsDark: Bool
        if palette == .lightIvory {
            wantsDark = false
        } else {
            switch mode {
            case .dark: wantsDark = true
            case .light: wantsDark = false
            case .system: wantsDark = (systemScheme == .dark)
            }
        }

        switch (palette, wantsDark) {
        case (.midnightGold, true):
            return .init(
                primary: Color(hex: 0xD4AF6A), secondary: Color(hex: 0xE8D5A8), tertiary: Color(hex: 0xA78BFA),
                background: Color(hex: 0x09090F), surface: Color(hex: 0x16161F), surfaceElevated: Color(hex: 0x222230),
                onSurface: Color(hex: 0xF5EFE3), onSurfaceMuted: Color(hex: 0xB3AA9C), isDark: true
            )
        case (.midnightGold, false):
            return .init(
                primary: Color(hex: 0x8A6D2F), secondary: Color(hex: 0xA8894A), tertiary: Color(hex: 0x6D4AC8),
                background: Color(hex: 0xF6EFE2), surface: Color(hex: 0xFFFAF0), surfaceElevated: Color(hex: 0xEDE4D3),
                onSurface: Color(hex: 0x211A10), onSurfaceMuted: Color(hex: 0x6A5E4B), isDark: false
            )
        case (.royalPurple, true):
            return .init(
                primary: Color(hex: 0xB79CFF), secondary: Color(hex: 0xD6C6FF), tertiary: Color(hex: 0xE8C87A),
                background: Color(hex: 0x11091D), surface: Color(hex: 0x1E1533), surfaceElevated: Color(hex: 0x2B1E47),
                onSurface: Color(hex: 0xF1EAFB), onSurfaceMuted: Color(hex: 0xABA0C6), isDark: true
            )
        case (.royalPurple, false):
            return .init(
                primary: Color(hex: 0x5B3FA8), secondary: Color(hex: 0x7A5CC4), tertiary: Color(hex: 0x8A6D2F),
                background: Color(hex: 0xF3EDFA), surface: Color(hex: 0xFBF8FF), surfaceElevated: Color(hex: 0xE8DFF5),
                onSurface: Color(hex: 0x1E1433), onSurfaceMuted: Color(hex: 0x61557A), isDark: false
            )
        case (.oceanSapphire, true):
            return .init(
                primary: Color(hex: 0x6FB7FF), secondary: Color(hex: 0x9ED8FF), tertiary: Color(hex: 0xD4AF6A),
                background: Color(hex: 0x061224), surface: Color(hex: 0x0D2138), surfaceElevated: Color(hex: 0x173454),
                onSurface: Color(hex: 0xEAF3FC), onSurfaceMuted: Color(hex: 0x92ABC5), isDark: true
            )
        case (.oceanSapphire, false):
            return .init(
                primary: Color(hex: 0x1F5FD6), secondary: Color(hex: 0x2F6FE8), tertiary: Color(hex: 0x8A6D2F),
                background: Color(hex: 0xEEF4FB), surface: Color(hex: 0xFFFFFF), surfaceElevated: Color(hex: 0xE1EAF6),
                onSurface: Color(hex: 0x111A2C), onSurfaceMuted: Color(hex: 0x54637C), isDark: false
            )
        case (.roseQuartz, true):
            return .init(
                primary: Color(hex: 0xF2A7C3), secondary: Color(hex: 0xF8CBD8), tertiary: Color(hex: 0xE8C87A),
                background: Color(hex: 0x190D15), surface: Color(hex: 0x2A1824), surfaceElevated: Color(hex: 0x3D2434),
                onSurface: Color(hex: 0xF9EEF3), onSurfaceMuted: Color(hex: 0xBCA0AD), isDark: true
            )
        case (.roseQuartz, false):
            return .init(
                primary: Color(hex: 0xA84A6B), secondary: Color(hex: 0xC46A88), tertiary: Color(hex: 0x8A6D2F),
                background: Color(hex: 0xFBF1F5), surface: Color(hex: 0xFFFFFC), surfaceElevated: Color(hex: 0xF2E2E8),
                onSurface: Color(hex: 0x2A1420), onSurfaceMuted: Color(hex: 0x745464), isDark: false
            )
        case (.emerald, true):
            return .init(
                primary: Color(hex: 0xB8E356), secondary: Color(hex: 0xC9E88A), tertiary: Color(hex: 0x62C8A5),
                background: Color(hex: 0x0C120B), surface: Color(hex: 0x161D12), surfaceElevated: Color(hex: 0x242F1C),
                onSurface: Color(hex: 0xF0F3E8), onSurfaceMuted: Color(hex: 0x9CA690), isDark: true
            )
        case (.emerald, false):
            return .init(
                primary: Color(hex: 0x3E6B04), secondary: Color(hex: 0x5E930C), tertiary: Color(hex: 0x2C7A68),
                background: Color(hex: 0xF3F6EB), surface: Color(hex: 0xFFFFFF), surfaceElevated: Color(hex: 0xE5EAD9),
                onSurface: Color(hex: 0x141810), onSurfaceMuted: Color(hex: 0x596250), isDark: false
            )
        case (.lightIvory, _):
            return .init(
                primary: Color(hex: 0x9A7B2D), secondary: Color(hex: 0x6D4AC8), tertiary: Color(hex: 0xB76E79),
                background: Color(hex: 0xF8F3EA), surface: Color(hex: 0xFFFFF8), surfaceElevated: Color(hex: 0xEFE7D8),
                onSurface: Color(hex: 0x241C10), onSurfaceMuted: Color(hex: 0x736755), isDark: false
            )
        }
    }

    static func swatches(for palette: ThemePalette) -> [Color] {
        let s = resolve(palette: palette, mode: palette == .lightIvory ? .light : .dark, systemScheme: .dark)
        return [s.background, s.primary, s.secondary, s.tertiary]
    }
}

extension Color {
    init(hex: UInt32, alpha: Double = 1.0) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255.0,
            green: Double((hex >> 8) & 0xFF) / 255.0,
            blue: Double(hex & 0xFF) / 255.0,
            opacity: alpha
        )
    }
}

private struct ThemeColorsKey: EnvironmentKey {
    static let defaultValue = SonovaPaletteColors.resolve(palette: .midnightGold, mode: .dark, systemScheme: .dark)
}

extension EnvironmentValues {
    var sonovaColors: SonovaPaletteColors {
        get { self[ThemeColorsKey.self] }
        set { self[ThemeColorsKey.self] = newValue }
    }
}

// MARK: - Ambient Liquid Glass Atmosphere

struct SonovaAmbientBackground: View {
    @Environment(\.sonovaColors) private var colors
    var intensity: Double = 1.0

    var body: some View {
        GeometryReader { geo in
            ZStack {
                colors.background

                // Top-left primary glow orb
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [colors.primary.opacity((colors.isDark ? 0.30 : 0.24) * intensity), .clear],
                            center: .center,
                            startRadius: 10,
                            endRadius: geo.size.width * 0.65
                        )
                    )
                    .frame(width: geo.size.width * 1.3, height: geo.size.width * 1.3)
                    .offset(x: -geo.size.width * 0.34, y: -geo.size.height * 0.30)

                // Top-right tertiary iridescent orb
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [colors.tertiary.opacity((colors.isDark ? 0.24 : 0.18) * intensity), .clear],
                            center: .center,
                            startRadius: 10,
                            endRadius: geo.size.width * 0.6
                        )
                    )
                    .frame(width: geo.size.width * 1.15, height: geo.size.width * 1.15)
                    .offset(x: geo.size.width * 0.42, y: -geo.size.height * 0.10)

                // Bottom secondary depth orb
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [colors.secondary.opacity((colors.isDark ? 0.16 : 0.16) * intensity), .clear],
                            center: .center,
                            startRadius: 10,
                            endRadius: geo.size.width * 0.65
                        )
                    )
                    .frame(width: geo.size.width * 1.25, height: geo.size.width * 1.25)
                    .offset(x: -geo.size.width * 0.12, y: geo.size.height * 0.42)
            }
            .frame(width: geo.size.width, height: geo.size.height)
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
    }
}

struct SonovaArtworkBackdrop: View {
    let urlString: String?
    @Environment(\.sonovaColors) private var colors

    var body: some View {
        ZStack {
            SonovaAmbientBackground(intensity: 1.25)

            if let s = urlString, let url = URL(string: s) {
                AsyncImage(url: url) { phase in
                    if case .success(let img) = phase {
                        img.resizable()
                            .scaledToFill()
                            .blur(radius: 62)
                            .saturation(1.35)
                            .opacity(colors.isDark ? 0.55 : 0.38)
                    }
                }
                .ignoresSafeArea()
            }

            LinearGradient(
                colors: [
                    colors.background.opacity(colors.isDark ? 0.35 : 0.45),
                    colors.background.opacity(colors.isDark ? 0.68 : 0.72),
                    colors.background.opacity(colors.isDark ? 0.90 : 0.88)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()
        }
        .allowsHitTesting(false)
    }
}

// MARK: - Liquid Glass Surface System (iOS 26/27 native + frosted specular fallback)

extension View {
    @ViewBuilder
    func sonovaGlass<S: InsettableShape>(
        in shape: S,
        colors: SonovaPaletteColors,
        interactive: Bool = false,
        tint: Color? = nil,
        elevated: Bool = false
    ) -> some View {
        if #available(iOS 26.0, *) {
            modifier(SonovaLiquidGlassModifier(shape: shape, interactive: interactive, tint: tint))
        } else {
            modifier(SonovaFallbackGlassModifier(shape: shape, colors: colors, tint: tint, elevated: elevated))
        }
    }

    /// Subtle translucent card panel for grouped list/carousel content (avoids heavy nested glass).
    func sonovaFrostedPanel(colors: SonovaPaletteColors, cornerRadius: CGFloat = 20) -> some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        return self
            .background {
                shape
                    .fill(colors.surface.opacity(colors.isDark ? 0.46 : 0.60))
                    .background(.ultraThinMaterial, in: shape)
            }
            .overlay {
                shape.strokeBorder(
                    LinearGradient(
                        colors: [colors.glassBorderTop.opacity(0.65), colors.glassBorderBottom.opacity(0.35), .clear],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 0.75
                )
            }
            .clipShape(shape)
    }
}

@available(iOS 26.0, *)
private struct SonovaLiquidGlassModifier<S: InsettableShape>: ViewModifier {
    let shape: S
    let interactive: Bool
    let tint: Color?

    func body(content: Content) -> some View {
        content.glassEffect(resolvedGlass, in: shape)
    }

    private var resolvedGlass: Glass {
        let g = Glass.regular.tint(tint)
        return interactive ? g.interactive() : g
    }
}

private struct SonovaFallbackGlassModifier<S: InsettableShape>: ViewModifier {
    let shape: S
    let colors: SonovaPaletteColors
    let tint: Color?
    let elevated: Bool

    func body(content: Content) -> some View {
        content
            .background {
                shape
                    .fill(tint?.opacity(colors.isDark ? 0.28 : 0.22) ?? colors.glassTint)
                    .background(.ultraThinMaterial, in: shape)
                    .shadow(color: elevated ? Color.black.opacity(colors.isDark ? 0.40 : 0.14) : .clear, radius: 18, y: 8)
            }
            .overlay {
                shape.strokeBorder(
                    LinearGradient(
                        colors: [colors.glassBorderTop, Color.white.opacity(0.05), colors.glassBorderBottom],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 0.9
                )
            }
            .clipShape(shape)
    }
}

struct SonovaEqualizerBars: View {
    let isPlaying: Bool
    var color: Color
    var height: CGFloat = 14

    var body: some View {
        TimelineView(.animation(minimumInterval: 0.18, paused: !isPlaying)) { context in
            let t = context.date.timeIntervalSinceReferenceDate
            HStack(alignment: .bottom, spacing: 2) {
                bar(phase: t * 6.0, base: 0.35)
                bar(phase: t * 8.2 + 1.4, base: 0.55)
                bar(phase: t * 5.4 + 2.8, base: 0.40)
            }
            .frame(height: height)
        }
    }

    private func bar(phase: Double, base: Double) -> some View {
        let scale = isPlaying ? max(0.22, min(1.0, base + 0.45 * abs(sin(phase)))) : 0.25
        return Capsule()
            .fill(color)
            .frame(width: 2.5, height: height * scale)
            .animation(.easeInOut(duration: 0.16), value: scale)
    }
}

struct L10n {
    let lang: AppLanguage
    var isFa: Bool { lang == .fa }

    var home: String { isFa ? "خانه" : "Home" }
    var search: String { isFa ? "جستجو" : "Search" }
    var radio: String { isFa ? "رادیو" : "Radio" }
    var library: String { isFa ? "کتابخانه" : "Library" }
    var settings: String { isFa ? "تنظیمات" : "Settings" }

    var searchPlaceholder: String { isFa ? "آهنگ، خواننده یا لینک پیست کن..." : "Search songs, artists, or paste a link..." }
    var trending: String { isFa ? "پرطرفدارها" : "Trending Now" }
    var explorePlaylists: String { isFa ? "پلی‌لیست‌های برگزیده" : "Explore Playlists" }
    var recentlyPlayed: String { isFa ? "پخش‌شده‌های اخیر" : "Recently Played" }
    var dailyMix: String { isFa ? "میکس روزانه" : "Daily Mix" }
    var newReleases: String { isFa ? "آثار جدید" : "New Releases" }
    var shuffleAll: String { isFa ? "پخش تصادفی" : "Shuffle All" }
    var favorites: String { isFa ? "علاقه‌مندی‌ها" : "Favorites" }
    var downloads: String { isFa ? "دانلودها" : "Downloads" }
    var playlists: String { isFa ? "پلی‌لیست‌ها" : "Playlists" }
    var importFiles: String { isFa ? "افزودن فایل از گوشی" : "Import from Files" }
    var duplicates: String { isFa ? "پیدا کردن تکراری‌ها" : "Duplicate Finder" }
    var stats: String { isFa ? "آمار شنیدن" : "Listening Stats" }
    var liveRadio: String { isFa ? "رادیو زنده" : "Live Radio" }
    var seedStations: String { isFa ? "ایستگاه هوشمند" : "Seed Stations" }
    var lyrics: String { isFa ? "متن آهنگ" : "Lyrics" }
    var queue: String { isFa ? "صف پخش" : "Queue" }
    var sleepTimer: String { isFa ? "تایمر خواب" : "Sleep Timer" }
    var equalizer: String { isFa ? "اکولایزر" : "Equalizer" }
    var speed: String { isFa ? "سرعت پخش" : "Speed" }
    var offlineMode: String { isFa ? "حالت آفلاین" : "Offline Mode" }
    var appearance: String { isFa ? "ظاهر و تم" : "Appearance" }
    var language: String { isFa ? "زبان برنامه" : "Language" }
    var audioQuality: String { isFa ? "کیفیت دانلود / پخش" : "Audio Quality" }
    var storage: String { isFa ? "حافظه و تاریخچه" : "Storage & Data" }
    var clearCache: String { isFa ? "پاک کردن کش" : "Clear Cache" }
    var exportM3U: String { isFa ? "خروجی M3U" : "Export M3U" }
    var startRadio: String { isFa ? "شروع رادیو از این آهنگ" : "Start Radio Station" }
    var downloadAll: String { isFa ? "دانلود همه" : "Download All" }
    var noResults: String { isFa ? "چیزی پیدا نشد" : "No results found" }
    var loading: String { isFa ? "در حال بارگذاری..." : "Loading..." }
}
