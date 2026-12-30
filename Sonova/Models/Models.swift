import Foundation
import SwiftUI

// MARK: - Core Music Models

struct SonovaTrack: Identifiable, Codable, Hashable {
    var id: String
    var title: String
    var artist: String
    var artistId: String?
    var album: String?
    var albumId: String?
    var durationSec: Int
    var artworkURL: String?
    var previewURL: String?
    var directStreamURL: String?
    var localFileName: String?
    var sourceLabel: String // e.g. "Deezer", "Apple Music", "Audius", "JioSaavn", "Local"
    var isRadioStream: Bool = false
    var radioCountry: String?
    var radioTags: String?
    var bitrateKbps: Int?
    var playCount: Int = 0
    var addedAt: Date = Date()

    var formattedDuration: String {
        if isRadioStream { return "LIVE" }
        guard durationSec > 0 else { return "--:--" }
        let m = durationSec / 60
        let s = durationSec % 60
        return String(format: "%d:%02d", m, s)
    }

    var localURL: URL? {
        guard let name = localFileName, !name.isEmpty else { return nil }
        let dir = DownloadManager.downloadsDirectory
        let url = dir.appendingPathComponent(name)
        return FileManager.default.fileExists(atPath: url.path) ? url : nil
    }

    var isOfflineAvailable: Bool { localURL != nil }

    var dedupeKey: String {
        let t = title.lowercased().trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: "\\(.*?\\)|\\[.*?\\]", with: "", options: .regularExpression)
            .trimmingCharacters(in: .whitespacesAndNewlines)
        let a = artist.lowercased().split(separator: ",").first.map(String.init)?
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return "\(t)|\(a)"
    }
}

struct SonovaArtist: Identifiable, Codable, Hashable {
    var id: String
    var name: String
    var artworkURL: String?
    var fans: Int?
    var source: String
}

struct SonovaAlbum: Identifiable, Codable, Hashable {
    var id: String
    var title: String
    var artist: String
    var artworkURL: String?
    var trackCount: Int?
    var source: String
}

struct SonovaPlaylist: Identifiable, Codable, Hashable {
    var id: String
    var title: String
    var subtitle: String?
    var artworkURL: String?
    var tracks: [SonovaTrack]
    var isUserCreated: Bool = true
    var isRemoteCollection: Bool = false
    var createdAt: Date = Date()
}

struct LyricLine: Identifiable, Hashable {
    let id = UUID()
    let timeSec: Double? // nil for plain unsynced lyrics
    let text: String
}

struct ResolvedStream: Hashable {
    let url: URL
    let source: String
    let bitrateKbps: Int?
    let isPreview: Bool
}

struct DownloadJob: Identifiable, Hashable {
    let id: String
    var track: SonovaTrack
    var progress: Double = 0
    var bytesReceived: Int64 = 0
    var totalBytes: Int64 = 0
    var status: Status = .queued
    var errorMessage: String?

    enum Status: String, Hashable {
        case queued, resolving, downloading, completed, failed, cancelled
    }
}

// MARK: - Enums & Settings

enum SearchCategory: String, CaseIterable, Identifiable {
    case all, songs, artists, albums, playlists
    var id: String { rawValue }
    func label(_ lang: AppLanguage) -> String {
        switch (self, lang) {
        case (.all, .en): return "All"
        case (.songs, .en): return "Songs"
        case (.artists, .en): return "Artists"
        case (.albums, .en): return "Albums"
        case (.playlists, .en): return "Playlists"
        case (.all, .fa): return "همه"
        case (.songs, .fa): return "آهنگ‌ها"
        case (.artists, .fa): return "خواننده‌ها"
        case (.albums, .fa): return "آلبوم‌ها"
        case (.playlists, .fa): return "پلی‌لیست‌ها"
        }
    }
}

enum RepeatMode: String, Codable, CaseIterable {
    case off, all, one
    var next: RepeatMode {
        switch self {
        case .off: return .all
        case .all: return .one
        case .one: return .off
        }
    }
    var iconName: String {
        switch self {
        case .off: return "repeat"
        case .all: return "repeat"
        case .one: return "repeat.1"
        }
    }
}

enum AudioQualityCap: Int, Codable, CaseIterable, Identifiable {
    case k128 = 128
    case k192 = 192
    case k320 = 320
    case original = 9999
    var id: Int { rawValue }
    var label: String {
        self == .original ? "Original" : "\(rawValue) kbps"
    }
}

enum EQPreset: String, Codable, CaseIterable, Identifiable {
    case flat, bassBoost, pop, rock, vocal, electronic
    var id: String { rawValue }
    var displayName: String {
        switch self {
        case .flat: return "Flat"
        case .bassBoost: return "Bass Boost"
        case .pop: return "Pop"
        case .rock: return "Rock"
        case .vocal: return "Vocal"
        case .electronic: return "Electronic"
        }
    }
    /// Gains in dB for [60, 230, 910, 3600, 7500, 14000] Hz
    var gains: [Float] {
        switch self {
        case .flat: return [0, 0, 0, 0, 0, 0]
        case .bassBoost: return [6, 4.5, 1.5, 0, 0, 1]
        case .pop: return [-1, 2, 4, 3, 1, -0.5]
        case .rock: return [4, 2.5, -1, 1.5, 3.5, 4]
        case .vocal: return [-2, -1, 3, 4.5, 2.5, 0]
        case .electronic: return [5, 3, 0, 1.5, 3.5, 4.5]
        }
    }
}

enum AppLanguage: String, Codable, CaseIterable, Identifiable {
    case en, fa
    var id: String { rawValue }
    var displayName: String { self == .en ? "English" : "فارسی (RTL)" }
    var layoutDirection: LayoutDirection { self == .fa ? .rightToLeft : .leftToRight }
    var locale: Locale { Locale(identifier: rawValue) }
}

enum ThemeMode: String, Codable, CaseIterable, Identifiable {
    case system, dark, light
    var id: String { rawValue }
    func label(_ lang: AppLanguage) -> String {
        switch (self, lang) {
        case (.system, .en): return "System"
        case (.dark, .en): return "Dark"
        case (.light, .en): return "Light"
        case (.system, .fa): return "سیستم"
        case (.dark, .fa): return "تاریک"
        case (.light, .fa): return "روشن"
        }
    }
}

enum ThemePalette: String, Codable, CaseIterable, Identifiable {
    case midnightGold, royalPurple, oceanSapphire, roseQuartz, emerald, lightIvory
    var id: String { rawValue }
    var displayName: String {
        switch self {
        case .midnightGold: return "Midnight Gold"
        case .royalPurple: return "Royal Purple"
        case .oceanSapphire: return "Ocean Sapphire"
        case .roseQuartz: return "Rose Quartz"
        case .emerald: return "Emerald"
        case .lightIvory: return "Light Ivory"
        }
    }
}

enum TabRoute: Int, Hashable {
    case home, search, radio, library, settings
}
