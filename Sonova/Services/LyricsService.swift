import Foundation

actor LyricsService {
    static let shared = LyricsService()

    private var cache: [String: [LyricLine]] = [:]

    func fetchLyrics(for track: SonovaTrack) async -> [LyricLine] {
        if let hit = cache[track.id] { return hit }
        guard !track.isRadioStream else { return [] }

        let title = track.title.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
        let artist = (track.artist.split(separator: ",").first.map(String.init) ?? track.artist)
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""

        // Try exact /api/get first
        if let url = URL(string: "https://lrclib.net/api/get?track_name=\(title)&artist_name=\(artist)"),
           let (data, resp) = try? await URLSession.shared.data(from: url),
           (resp as? HTTPURLResponse)?.statusCode == 200,
           let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any] {
            let lines = parseResponse(obj)
            if !lines.isEmpty {
                cache[track.id] = lines
                return lines
            }
        }

        // Fallback to /api/search
        let q = "\(track.title) \(track.artist)".addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
        if let url = URL(string: "https://lrclib.net/api/search?q=\(q)"),
           let (data, resp) = try? await URLSession.shared.data(from: url),
           (resp as? HTTPURLResponse)?.statusCode == 200,
           let arr = try? JSONSerialization.jsonObject(with: data) as? [[String: Any]] {
            for obj in arr.prefix(5) {
                let lines = parseResponse(obj)
                if !lines.isEmpty {
                    cache[track.id] = lines
                    return lines
                }
            }
        }
        return []
    }

    private func parseResponse(_ obj: [String: Any]) -> [LyricLine] {
        if let synced = obj["syncedLyrics"] as? String, !synced.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            let parsed = parseLRC(synced)
            if !parsed.isEmpty { return parsed }
        }
        if let plain = obj["plainLyrics"] as? String, !plain.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return plain.components(separatedBy: .newlines)
                .map { $0.trimmingCharacters(in: .whitespaces) }
                .filter { !$0.isEmpty }
                .map { LyricLine(timeSec: nil, text: $0) }
        }
        return []
    }

    private func parseLRC(_ lrc: String) -> [LyricLine] {
        var result: [LyricLine] = []
        let regex = try? NSRegularExpression(pattern: "\\[(\\d{1,2}):(\\d{2})(?:\\.(\\d{1,3}))?\\](.*)")
        for raw in lrc.components(separatedBy: .newlines) {
            let ns = raw as NSString
            guard let m = regex?.firstMatch(in: raw, range: NSRange(location: 0, length: ns.length)) else { continue }
            let min = Double(ns.substring(with: m.range(at: 1))) ?? 0
            let sec = Double(ns.substring(with: m.range(at: 2))) ?? 0
            var frac = 0.0
            if m.range(at: 3).location != NSNotFound {
                let s = ns.substring(with: m.range(at: 3))
                frac = (Double(s) ?? 0) / pow(10, Double(s.count))
            }
            let text = ns.substring(with: m.range(at: 4)).trimmingCharacters(in: .whitespaces)
            guard !text.isEmpty else { continue }
            result.append(LyricLine(timeSec: min * 60 + sec + frac, text: text))
        }
        return result.sorted { ($0.timeSec ?? 0) < ($1.timeSec ?? 0) }
    }
}
