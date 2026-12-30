import Foundation
import Observation

@MainActor
@Observable
final class LibraryStore {
    static let shared = LibraryStore()

    var language: AppLanguage = .en { didSet { saveSettings() } }
    var themeMode: ThemeMode = .dark { didSet { saveSettings() } }
    var palette: ThemePalette = .midnightGold { didSet { saveSettings() } }
    var qualityCap: AudioQualityCap = .k320 { didSet { saveSettings() } }
    var offlineMode: Bool = false { didSet { saveSettings() } }
    var eqPreset: EQPreset = .flat { didSet { saveSettings() } }
    var loudnessBalance: Bool = false { didSet { saveSettings() } }

    var favorites: [SonovaTrack] = [] { didSet { saveLibrary() } }
    var downloadedTracks: [SonovaTrack] = [] { didSet { saveLibrary() } }
    var recentlyPlayed: [SonovaTrack] = [] { didSet { saveLibrary() } }
    var playlists: [SonovaPlaylist] = [] { didSet { saveLibrary() } }
    var searchHistory: [String] = [] { didSet { saveLibrary() } }
    var playCounts: [String: Int] = [:] { didSet { saveLibrary() } }

    private struct PersistedLibrary: Codable {
        var favorites: [SonovaTrack]
        var downloadedTracks: [SonovaTrack]
        var recentlyPlayed: [SonovaTrack]
        var playlists: [SonovaPlaylist]
        var searchHistory: [String]
        var playCounts: [String: Int]
    }

    private let fileURL: URL = {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
        return docs.appendingPathComponent("sonova_library.json")
    }()

    private var isLoading = false

    init() {
        loadSettings()
        loadLibrary()
        DownloadManager.shared.onTrackDownloaded = { [weak self] track, fileName, kbps in
            self?.registerOfflineTrack(track, fileName: fileName, bitrateKbps: kbps)
        }
    }

    func isFavorite(_ track: SonovaTrack) -> Bool {
        favorites.contains { $0.id == track.id }
    }

    func toggleFavorite(_ track: SonovaTrack) {
        if let idx = favorites.firstIndex(where: { $0.id == track.id }) {
            favorites.remove(at: idx)
        } else {
            favorites.insert(track, at: 0)
        }
    }

    func registerOfflineTrack(_ track: SonovaTrack, fileName: String, bitrateKbps: Int?) {
        var copy = track
        copy.localFileName = fileName
        copy.bitrateKbps = bitrateKbps
        if let idx = downloadedTracks.firstIndex(where: { $0.id == copy.id }) {
            downloadedTracks[idx] = copy
        } else {
            downloadedTracks.insert(copy, at: 0)
        }
    }

    func deleteDownloaded(_ track: SonovaTrack) {
        if let url = track.localURL {
            try? FileManager.default.removeItem(at: url)
        }
        downloadedTracks.removeAll { $0.id == track.id }
    }

    func offlineCopy(of track: SonovaTrack) -> SonovaTrack {
        if let found = downloadedTracks.first(where: { $0.id == track.id }), found.isOfflineAvailable {
            return found
        }
        return track
    }

    func recordPlay(_ track: SonovaTrack) {
        let safe = offlineCopy(of: track)
        recentlyPlayed.removeAll { $0.id == safe.id }
        recentlyPlayed.insert(safe, at: 0)
        if recentlyPlayed.count > 50 { recentlyPlayed = Array(recentlyPlayed.prefix(50)) }
        playCounts[safe.id, default: 0] += 1
    }

    func recordSearch(_ query: String) {
        let q = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !q.isEmpty else { return }
        searchHistory.removeAll { $0.caseInsensitiveCompare(q) == .orderedSame }
        searchHistory.insert(q, at: 0)
        if searchHistory.count > 20 { searchHistory = Array(searchHistory.prefix(20)) }
    }

    func createPlaylist(title: String, tracks: [SonovaTrack] = []) {
        let name = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty else { return }
        playlists.insert(SonovaPlaylist(id: UUID().uuidString, title: name, tracks: tracks, isUserCreated: true), at: 0)
    }

    func addTrack(_ track: SonovaTrack, to playlistId: String) {
        guard let idx = playlists.firstIndex(where: { $0.id == playlistId }) else { return }
        if !playlists[idx].tracks.contains(where: { $0.id == track.id }) {
            playlists[idx].tracks.append(track)
        }
    }

    func deletePlaylist(_ id: String) {
        playlists.removeAll { $0.id == id }
    }

    func findDuplicates() -> [[SonovaTrack]] {
        var groups: [String: [SonovaTrack]] = [:]
        for t in downloadedTracks {
            groups[t.dedupeKey, default: []].append(t)
        }
        return groups.values.filter { $0.count > 1 }
    }

    var allLocalTracks: [SonovaTrack] {
        var seen = Set<String>()
        var out: [SonovaTrack] = []
        for t in downloadedTracks + favorites {
            if seen.insert(t.id).inserted { out.append(t) }
        }
        return out
    }

    var totalPlays: Int { playCounts.values.reduce(0, +) }

    var mostPlayed: [SonovaTrack] {
        let all = downloadedTracks + favorites + recentlyPlayed
        var map: [String: SonovaTrack] = [:]
        for t in all { map[t.id] = t }
        return playCounts.sorted { $0.value > $1.value }.prefix(10).compactMap { key, count in
            guard var t = map[key] else { return nil }
            t.playCount = count
            return t
        }
    }

    func exportM3U(for playlist: SonovaPlaylist) -> URL? {
        var lines = ["#EXTM3U", "#PLAYLIST:\(playlist.title)"]
        for t in playlist.tracks {
            lines.append("#EXTINF:\(t.durationSec),\(t.artist) - \(t.title)")
            if let local = t.localFileName {
                lines.append(local)
            } else if let direct = t.directStreamURL ?? t.previewURL {
                lines.append(direct)
            } else {
                lines.append("sonova://track/\(t.id)")
            }
        }
        let safeName = playlist.title.replacingOccurrences(of: "[^a-zA-Z0-9_-]", with: "_", options: .regularExpression)
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("\(safeName).m3u8")
        do {
            try lines.joined(separator: "\n").write(to: url, atomically: true, encoding: .utf8)
            return url
        } catch {
            return nil
        }
    }

    func clearHistory() {
        recentlyPlayed.removeAll()
        searchHistory.removeAll()
        playCounts.removeAll()
    }

    func clearCaches() async {
        URLCache.shared.removeAllCachedResponses()
        await StreamResolver.shared.clearCache()
    }

    // MARK: - Persistence

    private func saveSettings() {
        guard !isLoading else { return }
        let d = UserDefaults.standard
        d.set(language.rawValue, forKey: "sv_lang")
        d.set(themeMode.rawValue, forKey: "sv_theme_mode")
        d.set(palette.rawValue, forKey: "sv_palette")
        d.set(qualityCap.rawValue, forKey: "sv_quality")
        d.set(offlineMode, forKey: "sv_offline")
        d.set(eqPreset.rawValue, forKey: "sv_eq")
        d.set(loudnessBalance, forKey: "sv_loudness")
    }

    private func loadSettings() {
        isLoading = true
        let d = UserDefaults.standard
        if let v = d.string(forKey: "sv_lang"), let e = AppLanguage(rawValue: v) { language = e }
        if let v = d.string(forKey: "sv_theme_mode"), let e = ThemeMode(rawValue: v) { themeMode = e }
        if let v = d.string(forKey: "sv_palette"), let e = ThemePalette(rawValue: v) { palette = e }
        if let e = AudioQualityCap(rawValue: d.integer(forKey: "sv_quality")) { qualityCap = e }
        offlineMode = d.bool(forKey: "sv_offline")
        if let v = d.string(forKey: "sv_eq"), let e = EQPreset(rawValue: v) { eqPreset = e }
        loudnessBalance = d.bool(forKey: "sv_loudness")
        isLoading = false
    }

    private func saveLibrary() {
        guard !isLoading else { return }
        let payload = PersistedLibrary(
            favorites: favorites,
            downloadedTracks: downloadedTracks,
            recentlyPlayed: recentlyPlayed,
            playlists: playlists,
            searchHistory: searchHistory,
            playCounts: playCounts
        )
        if let data = try? JSONEncoder().encode(payload) {
            try? data.write(to: fileURL, options: .atomic)
        }
    }

    private func loadLibrary() {
        isLoading = true
        if let data = try? Data(contentsOf: fileURL),
           let payload = try? JSONDecoder().decode(PersistedLibrary.self, from: data) {
            favorites = payload.favorites
            downloadedTracks = payload.downloadedTracks
            recentlyPlayed = payload.recentlyPlayed
            playlists = payload.playlists
            searchHistory = payload.searchHistory
            playCounts = payload.playCounts
        }
        isLoading = false
    }
}
