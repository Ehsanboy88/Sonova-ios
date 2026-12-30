import Foundation

/// Races non-DRM full-audio sources (JioSaavn 320/192/128 kbps m4a -> Audius -> Piped)
/// with strict title/artist/duration match gate, falling back to catalog 30s preview.
actor StreamResolver {
    static let shared = StreamResolver()

    private let jioBases = [
        "https://jiosaavn-api-beta.vercel.app",
        "https://jiosaavn-api-privatecvc2.vercel.app"
    ]
    private let pipedBases = [
        "https://api.piped.private.coffee",
        "https://pipedapi.kavin.rocks"
    ]

    private let session: URLSession = {
        let cfg = URLSessionConfiguration.default
        cfg.timeoutIntervalForRequest = 10
        cfg.timeoutIntervalForResource = 14
        return URLSession(configuration: cfg)
    }()

    private var cache: [String: ResolvedStream] = [:]

    func resolve(for track: SonovaTrack, maxKbps: Int) async -> ResolvedStream? {
        if let local = track.localURL {
            return ResolvedStream(url: local, source: "Offline", bitrateKbps: track.bitrateKbps, isPreview: false)
        }
        if let direct = track.directStreamURL, let u = URL(string: direct) {
            return ResolvedStream(url: u, source: track.sourceLabel, bitrateKbps: track.bitrateKbps, isPreview: false)
        }
        if let hit = cache[track.id] {
            return hit
        }

        // Race JioSaavn -> Audius -> Piped concurrently; take first verified full stream!
        let winner: ResolvedStream? = await withTaskGroup(of: ResolvedStream?.self) { group in
            group.addTask { await self.resolveJioSaavn(track: track, maxKbps: maxKbps) }
            group.addTask { await self.resolveAudius(track: track) }
            group.addTask { await self.resolvePiped(track: track, maxKbps: maxKbps) }

            for await result in group {
                if let result {
                    group.cancelAll()
                    return result
                }
            }
            return nil
        }

        if let winner {
            cache[track.id] = winner
            return winner
        }

        // Fallback to catalog 30s preview (labeled clearly in UI)
        if let p = track.previewURL, let u = URL(string: p) {
            return ResolvedStream(url: u, source: "\(track.sourceLabel) Preview", bitrateKbps: 128, isPreview: true)
        }
        return nil
    }

    func clearCache() {
        cache.removeAll()
    }

    // MARK: - JioSaavn (up to 320 kbps m4a)

    private func resolveJioSaavn(track: SonovaTrack, maxKbps: Int) async -> ResolvedStream? {
        let queries = ["\(track.title) \(track.artist)", track.title]
        for q in queries {
            guard let enc = q.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) else { continue }
            for base in jioBases {
                if Task.isCancelled { return nil }
                guard let url = URL(string: "\(base)/search/songs?query=\(enc)"),
                      let data = try? await get(url),
                      let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                      let rows = (json["data"] as? [String: Any])?["results"] as? [[String: Any]] else { continue }

                for row in rows.prefix(6) {
                    let candTitle = decodeHTML(row["name"] as? String ?? "")
                    let candArtist = jioArtist(row)
                    let candDur = (row["duration"] as? String).flatMap(Int.init) ?? (row["duration"] as? Int)
                    guard matches(track: track, candTitle: candTitle, candArtist: candArtist, candDuration: candDur) else { continue }

                    let dlRows = row["downloadUrl"] as? [[String: Any]] ?? []
                    let options: [(Int, URL)] = dlRows.compactMap { item in
                        guard let s = (item["link"] as? String) ?? (item["url"] as? String),
                              let u = URL(string: s), s.hasPrefix("http") else { return nil }
                        let digits = (item["quality"] as? String)?.filter(\.isNumber) ?? ""
                        return (Int(digits) ?? 0, u)
                    }.sorted { $0.0 < $1.0 }

                    guard let chosen = options.last(where: { $0.0 <= maxKbps }) ?? options.first else { continue }
                    return ResolvedStream(url: chosen.1, source: "JioSaavn", bitrateKbps: chosen.0 > 0 ? chosen.0 : nil, isPreview: false)
                }
            }
        }
        return nil
    }

    // MARK: - Audius direct stream

    private func resolveAudius(track: SonovaTrack) async -> ResolvedStream? {
        let q = "\(track.title) \(track.artist)"
        guard let enc = q.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed),
              let url = URL(string: "https://discoveryprovider.audius.co/v1/tracks/search?query=\(enc)&app_name=Sonova"),
              let data = try? await get(url),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let rows = json["data"] as? [[String: Any]] else { return nil }

        for row in rows.prefix(5) {
            guard let id = row["id"] as? String else { continue }
            let candTitle = row["title"] as? String ?? ""
            let candArtist = (row["user"] as? [String: Any])?["name"] as? String ?? ""
            let candDur = row["duration"] as? Int
            if matches(track: track, candTitle: candTitle, candArtist: candArtist, candDuration: candDur),
               let streamURL = URL(string: "https://discoveryprovider.audius.co/v1/tracks/\(id)/stream?app_name=Sonova") {
                return ResolvedStream(url: streamURL, source: "Audius", bitrateKbps: 320, isPreview: false)
            }
        }
        return nil
    }

    // MARK: - Piped audio fallback

    private func resolvePiped(track: SonovaTrack, maxKbps: Int) async -> ResolvedStream? {
        let q = "\(track.title) \(track.artist) audio"
        guard let enc = q.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) else { return nil }
        for base in pipedBases {
            if Task.isCancelled { return nil }
            guard let searchURL = URL(string: "\(base)/search?q=\(enc)&filter=music_songs"),
                  let data = try? await get(searchURL),
                  let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let items = json["items"] as? [[String: Any]] else { continue }

            for item in items.prefix(4) {
                let candTitle = item["title"] as? String ?? ""
                let candArtist = item["uploaderName"] as? String ?? ""
                let candDur = item["duration"] as? Int
                let path = item["url"] as? String ?? ""
                guard path.contains("v="),
                      let videoId = path.components(separatedBy: "v=").last?.components(separatedBy: "&").first,
                      matches(track: track, candTitle: candTitle, candArtist: candArtist, candDuration: candDur),
                      let streamMetaURL = URL(string: "\(base)/streams/\(videoId)"),
                      let sData = try? await get(streamMetaURL),
                      let sJson = try? JSONSerialization.jsonObject(with: sData) as? [String: Any],
                      let audioStreams = sJson["audioStreams"] as? [[String: Any]] else { continue }

                let candidates: [(Int, URL)] = audioStreams.compactMap { row in
                    let mime = (row["mimeType"] as? String ?? "").lowercased()
                    guard mime.contains("mp4") || mime.contains("m4a"),
                          let s = row["url"] as? String,
                          let u = URL(string: s) else { return nil }
                    let bps = row["bitrate"] as? Int ?? 0
                    return (bps / 1000, u)
                }.sorted { $0.0 < $1.0 }

                if let pick = candidates.last(where: { $0.0 <= maxKbps }) ?? candidates.first {
                    return ResolvedStream(url: pick.1, source: "Piped", bitrateKbps: pick.0 > 0 ? pick.0 : nil, isPreview: false)
                }
            }
        }
        return nil
    }

    // MARK: - Match Gate

    private func matches(track: SonovaTrack, candTitle: String, candArtist: String, candDuration: Int?) -> Bool {
        let ct = normalize(track.title)
        let nt = normalize(candTitle)
        guard !ct.isEmpty, !nt.isEmpty else { return false }
        let titleOK = nt == ct || nt.contains(ct) || ct.contains(nt)
        guard titleOK else { return false }

        // Avoid wrong covers/remixes unless original title requests them
        for bad in ["remix", "karaoke", "instrumental", "cover", "slowed", "sped up"] {
            if nt.contains(bad) && !ct.contains(bad) { return false }
        }

        let ca = normalize(track.artist.split(separator: ",").first.map(String.init) ?? track.artist)
        let na = normalize(candArtist)
        if !ca.isEmpty && !na.isEmpty {
            let artistTokens = ca.split(separator: " ").filter { $0.count >= 3 }
            let artistOK = na.contains(ca) || ca.contains(na) || (!artistTokens.isEmpty && artistTokens.contains(where: { na.contains($0) || nt.contains($0) }))
            if !artistOK { return false }
        }

        if track.durationSec > 30, let cd = candDuration, cd > 0 {
            if abs(cd - track.durationSec) > 18 { return false }
        }
        return true
    }

    private func normalize(_ s: String) -> String {
        s.lowercased()
            .replacingOccurrences(of: "\\(.*?\\)|\\[.*?\\]", with: " ", options: .regularExpression)
            .replacingOccurrences(of: "[^\\p{L}\\p{N}\\s]", with: " ", options: .regularExpression)
            .replacingOccurrences(of: "\\s+", with: " ", options: .regularExpression)
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private func jioArtist(_ row: [String: Any]) -> String {
        if let primary = (row["artists"] as? [String: Any])?["primary"] as? [[String: Any]] {
            let names = primary.compactMap { $0["name"] as? String }
            if !names.isEmpty { return names.joined(separator: ", ") }
        }
        return row["primaryArtists"] as? String ?? ""
    }

    private func decodeHTML(_ s: String) -> String {
        s.replacingOccurrences(of: "&quot;", with: "\"")
         .replacingOccurrences(of: "&#039;", with: "'")
         .replacingOccurrences(of: "&amp;", with: "&")
    }

    private func get(_ url: URL) async throws -> Data {
        var req = URLRequest(url: url)
        req.setValue("Mozilla/5.0 (iPhone; CPU iPhone OS 18_0 like Mac OS X)", forHTTPHeaderField: "User-Agent")
        let (data, resp) = try await session.data(for: req)
        guard let http = resp as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
            throw URLError(.badServerResponse)
        }
        return data
    }
}
