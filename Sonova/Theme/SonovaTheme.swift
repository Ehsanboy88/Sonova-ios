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
                background: Color(hex: 0x0B0B10), surface: Color(hex: 0x16161F), surfaceElevated: Color(hex: 0x20202D),
                onSurface: Color(hex: 0xF5EFE3), onSurfaceMuted: Color(hex: 0xACA497), isDark: true
            )
        case (.midnightGold, false):
            return .init(
                primary: Color(hex: 0x8A6D2F), secondary: Color(hex: 0xA8894A), tertiary: Color(hex: 0x6D4AC8),
                background: Color(hex: 0xF7F1E5), surface: Color(hex: 0xFFFAF0), surfaceElevated: Color(hex: 0xEDE4D3),
                onSurface: Color(hex: 0x211A10), onSurfaceMuted: Color(hex: 0x6A5E4B), isDark: false
            )
        case (.royalPurple, true):
            return .init(
                primary: Color(hex: 0xB79CFF), secondary: Color(hex: 0xD6C6FF), tertiary: Color(hex: 0xE8C87A),
                background: Color(hex: 0x120B1E), surface: Color(hex: 0x1E1533), surfaceElevated: Color(hex: 0x2A1E45),
                onSurface: Color(hex: 0xF1EAFB), onSurfaceMuted: Color(hex: 0xA89CC2), isDark: true
            )
        case (.royalPurple, false):
            return .init(
                primary: Color(hex: 0x5B3FA8), secondary: Color(hex: 0x7A5CC4), tertiary: Color(hex: 0x8A6D2F),
                background: Color(hex: 0xF4EFFA), surface: Color(hex: 0xFBF8FF), surfaceElevated: Color(hex: 0xE8DFF5),
                onSurface: Color(hex: 0x1E1433), onSurfaceMuted: Color(hex: 0x61557A), isDark: false
            )
        case (.oceanSapphire, true):
            return .init(
                primary: Color(hex: 0x6FB7FF), secondary: Color(hex: 0x9ED8FF), tertiary: Color(hex: 0xD4AF6A),
                background: Color(hex: 0x071426), surface: Color(hex: 0x0D2138), surfaceElevated: Color(hex: 0x16314F),
                onSurface: Color(hex: 0xEAF3FC), onSurfaceMuted: Color(hex: 0x90A8C2), isDark: true
            )
        case (.oceanSapphire, false):
            return .init(
                primary: Color(hex: 0x1F5FD6), secondary: Color(hex: 0x2F6FE8), tertiary: Color(hex: 0x8A6D2F),
                background: Color(hex: 0xF0F5FB), surface: Color(hex: 0xFFFFFF), surfaceElevated: Color(hex: 0xE1EAF6),
                onSurface: Color(hex: 0x111A2C), onSurfaceMuted: Color(hex: 0x54637C), isDark: false
            )
        case (.roseQuartz, true):
            return .init(
                primary: Color(hex: 0xF2A7C3), secondary: Color(hex: 0xF8CBD8), tertiary: Color(hex: 0xE8C87A),
                background: Color(hex: 0x1A0F16), surface: Color(hex: 0x2A1824), surfaceElevated: Color(hex: 0x3A2332),
                onSurface: Color(hex: 0xF9EEF3), onSurfaceMuted: Color(hex: 0xB89BA8), isDark: true
            )
        case (.roseQuartz, false):
            return .init(
                primary: Color(hex: 0xA84A6B), secondary: Color(hex: 0xC46A88), tertiary: Color(hex: 0x8A6D2F),
                background: Color(hex: 0xFBF2F5), surface: Color(hex: 0xFFFFFC), surfaceElevated: Color(hex: 0xF2E2E8),
                onSurface: Color(hex: 0x2A1420), onSurfaceMuted: Color(hex: 0x745464), isDark: false
            )
        case (.emerald, true):
            return .init(
                primary: Color(hex: 0xB8E356), secondary: Color(hex: 0xC9E88A), tertiary: Color(hex: 0xB9C4A8),
                background: Color(hex: 0x0E120B), surface: Color(hex: 0x161C11), surfaceElevated: Color(hex: 0x222B1A),
                onSurface: Color(hex: 0xF0F3E8), onSurfaceMuted: Color(hex: 0x9AA38F), isDark: true
            )
        case (.emerald, false):
            return .init(
                primary: Color(hex: 0x3E6B04), secondary: Color(hex: 0x5E930C), tertiary: Color(hex: 0x626B57),
                background: Color(hex: 0xF4F6EC), surface: Color(hex: 0xFFFFFF), surfaceElevated: Color(hex: 0xE5EAD9),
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
    var shuffleAll: String { isFa ? "پخش تصادفی همه" : "Shuffle All" }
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
