import Foundation

actor MusicCatalogService {
    static let shared = MusicCatalogService()

    private let session: URLSession = {
        let cfg = URLSessionConfiguration.default
        cfg.timeoutIntervalForRequest = 12
        cfg.timeoutIntervalForResource = 20
        return URLSession(configuration: cfg)
    }()

    // MARK: - Home Charts & Editorial Playlists

    func fetchTrendingTracks(limit: Int = 20) async -> [SonovaTrack] {
        guard let url = URL(string: "https://api.deezer.com/chart/0/tracks?limit=\(limit)") else { return [] }
        guard let data = try? await fetch(url),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let rows = json["data"] as? [[String: Any]] else { return [] }
        return rows.compactMap(parseDeezerTrack)
    }

    func fetchFeaturedPlaylists(limit: Int = 12) async -> [SonovaPlaylist] {
        guard let url = URL(string: "https://api.deezer.com/chart/0/playlists?limit=\(limit)") else { return [] }
        guard let data = try? await fetch(url),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let rows = json["data"] as? [[String: Any]] else { return [] }
        return rows.compactMap { row in
            guard let id = row["id"] else { return nil }
            let title = row["title"] as? String ?? "Playlist"
            let cover = (row["picture_big"] as? String) ?? (row["picture_medium"] as? String)
            let count = row["nb_tracks"] as? Int ?? 0
            return SonovaPlaylist(
                id: "dz_pl_\(id)",
                title: title,
                subtitle: count > 0 ? "\(count) tracks · Deezer" : "Deezer Editorial",
                artworkURL: cover,
                tracks: [],
                isUserCreated: false,
                isRemoteCollection: true
            )
        }
    }

    func fetchTopAlbums(limit: Int = 12) async -> [SonovaAlbum] {
        guard let url = URL(string: "https://api.deezer.com/chart/0/albums?limit=\(limit)") else { return [] }
        guard let data = try? await fetch(url),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let rows = json["data"] as? [[String: Any]] else { return [] }
        return rows.compactMap { row in
            guard let id = row["id"] else { return nil }
            let artistObj = row["artist"] as? [String: Any]
            return SonovaAlbum(
                id: "dz_al_\(id)",
                title: row["title"] as? String ?? "Album",
                artist: artistObj?["name"] as? String ?? "Unknown",
                artworkURL: (row["cover_big"] as? String) ?? (row["cover_medium"] as? String),
                trackCount: row["nb_tracks"] as? Int,
                source: "Deezer"
            )
        }
    }

    // MARK: - Unified Multi-Catalog Search (Deezer + Apple Music + Audius)

    struct SearchBundle {
        var tracks: [SonovaTrack] = []
        var artists: [SonovaArtist] = []
        var albums: [SonovaAlbum] = []
        var playlists: [SonovaPlaylist] = []
    }

    func searchAll(query: String) async -> SearchBundle {
        let q = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !q.isEmpty else { return SearchBundle() }

        // If user pasted a Spotify / Deezer / Apple / YouTube / SoundCloud URL, resolve it!
        if q.lowercased().hasPrefix("http://") || q.lowercased().hasPrefix("https://") {
            let resolved = await resolvePastedURL(q)
            return SearchBundle(tracks: resolved.tracks, playlists: resolved.playlists)
        }

        async let dzTracks = searchDeezerTracks(q)
        async let dzArtists = searchDeezerArtists(q)
        async let dzAlbums = searchDeezerAlbums(q)
        async let dzPlaylists = searchDeezerPlaylists(q)
        async let appleTracks = searchAppleTracks(q)
        async let audiusTracks = searchAudiusTracks(q)

        let (dt, da, dal, dpl, at, aut) = await (dzTracks, dzArtists, dzAlbums, dzPlaylists, appleTracks, audiusTracks)

        // Merge & deduplicate tracks preferring Deezer -> Apple -> Audius
        var seen = Set<String>()
        var mergedTracks: [SonovaTrack] = []
        for track in dt + at + aut {
            let key = track.dedupeKey
            if !seen.contains(key) {
                seen.insert(key)
                mergedTracks.append(track)
            }
        }
        return SearchBundle(tracks: mergedTracks, artists: da, albums: dal, playlists: dpl)
    }

    // MARK: - Details & Radio Seeds

    func fetchPlaylistTracks(remoteId: String) async -> [SonovaTrack] {
        let numericId = remoteId.replacingOccurrences(of: "dz_pl_", with: "")
        guard let url = URL(string: "https://api.deezer.com/playlist/\(numericId)/tracks?limit=100"),
              let data = try? await fetch(url),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let rows = json["data"] as? [[String: Any]] else { return [] }
        return rows.compactMap(parseDeezerTrack)
    }

    func fetchAlbumTracks(remoteId: String, fallbackArtwork: String?) async -> [SonovaTrack] {
        let numericId = remoteId.replacingOccurrences(of: "dz_al_", with: "")
        guard let url = URL(string: "https://api.deezer.com/album/\(numericId)"),
              let data = try? await fetch(url),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { return [] }
        let albumTitle = json["title"] as? String
        let artwork = (json["cover_big"] as? String) ?? fallbackArtwork
        let rows = (json["tracks"] as? [String: Any])?["data"] as? [[String: Any]] ?? []
        return rows.compactMap { row in
            var copy = row
            if copy["album"] == nil {
                copy["album"] = ["id": numericId, "title": albumTitle ?? "", "cover_big": artwork ?? ""]
            }
            return parseDeezerTrack(copy)
        }
    }

    func fetchArtistDetail(artistId: String) async -> (top: [SonovaTrack], albums: [SonovaAlbum], related: [SonovaArtist]) {
        let num = artistId.replacingOccurrences(of: "dz_ar_", with: "")
        async let td = fetchOptional("https://api.deezer.com/artist/\(num)/top?limit=25")
        async let ad = fetchOptional("https://api.deezer.com/artist/\(num)/albums?limit=20")
        async let rd = fetchOptional("https://api.deezer.com/artist/\(num)/related?limit=15")

        let (topData, albData, relData) = await (td, ad, rd)
        let top: [SonovaTrack] = topData.flatMap { (try? JSONSerialization.jsonObject(with: $0) as? [String: Any])?["data"] as? [[String: Any]] }?.compactMap(parseDeezerTrack) ?? []
        let albums: [SonovaAlbum] = albData.flatMap { (try? JSONSerialization.jsonObject(with: $0) as? [String: Any])?["data"] as? [[String: Any]] }?.compactMap { row in
            guard let id = row["id"] else { return nil }
            return SonovaAlbum(
                id: "dz_al_\(id)",
                title: row["title"] as? String ?? "Album",
                artist: "",
                artworkURL: (row["cover_big"] as? String) ?? (row["cover_medium"] as? String),
                trackCount: nil,
                source: "Deezer"
            )
        } ?? []
        let related: [SonovaArtist] = relData.flatMap { (try? JSONSerialization.jsonObject(with: $0) as? [String: Any])?["data"] as? [[String: Any]] }?.compactMap(parseDeezerArtist) ?? []
        return (top, albums, related)
    }

    private func fetchOptional(_ urlString: String) async -> Data? {
        guard let url = URL(string: urlString) else { return nil }
        return try? await fetch(url)
    }

    func buildRadioSeedQueue(from track: SonovaTrack) async -> [SonovaTrack] {
        var artistId = track.artistId
        if artistId == nil {
            let artists = await searchDeezerArtists(track.artist)
            artistId = artists.first?.id
        }
        guard let aid = artistId else {
            return await searchDeezerTracks(track.artist)
        }
        let detail = await fetchArtistDetail(artistId: aid)
        var pool = detail.top
        for related in detail.related.prefix(3) {
            let rel = await fetchArtistDetail(artistId: related.id)
            pool.append(contentsOf: rel.top.prefix(5))
        }
        var seen = Set<String>([track.dedupeKey])
        return pool.filter { seen.insert($0.dedupeKey).inserted }.shuffled()
    }

    // MARK: - Link Resolver (Spotify / Deezer / Apple / YouTube / SoundCloud)

    private func resolvePastedURL(_ urlString: String) async -> (tracks: [SonovaTrack], playlists: [SonovaPlaylist]) {
        guard let url = URL(string: urlString) else { return ([], []) }
        let host = url.host?.lowercased() ?? ""

        // Direct Deezer track / album / playlist links
        if host.contains("deezer.com") {
            let parts = url.pathComponents
            if let idx = parts.firstIndex(of: "track"), idx + 1 < parts.count {
                let id = parts[idx + 1]
                if let u = URL(string: "https://api.deezer.com/track/\(id)"),
                   let data = try? await fetch(u),
                   let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                   let track = parseDeezerTrack(json) {
                    return ([track], [])
                }
            }
            if let idx = parts.firstIndex(of: "playlist"), idx + 1 < parts.count {
                let id = parts[idx + 1]
                let tracks = await fetchPlaylistTracks(remoteId: id)
                return (tracks, [SonovaPlaylist(id: "dz_pl_\(id)", title: "Deezer Playlist", tracks: tracks, isUserCreated: false, isRemoteCollection: true)])
            }
            if let idx = parts.firstIndex(of: "album"), idx + 1 < parts.count {
                let id = parts[idx + 1]
                let tracks = await fetchAlbumTracks(remoteId: id, fallbackArtwork: nil)
                return (tracks, [])
            }
        }

        // Universal oEmbed / HTML <title> extraction for Spotify, Apple Music, YouTube, SoundCloud
        var queryTitle: String?
        if host.contains("spotify.com"),
           let oembed = URL(string: "https://open.spotify.com/oembed?url=\(urlString.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? "")"),
           let data = try? await fetch(oembed),
           let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] {
            queryTitle = json["title"] as? String
        } else if host.contains("soundcloud.com"),
                  let oembed = URL(string: "https://soundcloud.com/oembed?format=json&url=\(urlString.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? "")"),
                  let data = try? await fetch(oembed),
                  let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] {
            queryTitle = json["title"] as? String
        } else if host.contains("youtube.com") || host.contains("youtu.be"),
                  let oembed = URL(string: "https://www.youtube.com/oembed?format=json&url=\(urlString.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? "")"),
                  let data = try? await fetch(oembed),
                  let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] {
            queryTitle = json["title"] as? String
        } else if let data = try? await fetch(url), let html = String(data: data, encoding: .utf8) {
            if let range = html.range(of: "<title>(.*?)</title>", options: [.regularExpression, .caseInsensitive]) {
                queryTitle = String(html[range])
                    .replacingOccurrences(of: "<title>", with: "", options: .caseInsensitive)
                    .replacingOccurrences(of: "</title>", with: "", options: .caseInsensitive)
                    .replacingOccurrences(of: " - Apple Music", with: "")
                    .replacingOccurrences(of: "on Apple Music", with: "")
                    .replacingOccurrences(of: " - song and lyrics by ", with: " ")
                    .replacingOccurrences(of: " | Spotify", with: "")
            }
        }

        if let q = queryTitle?.trimmingCharacters(in: .whitespacesAndNewlines), !q.isEmpty {
            let clean = q
                .replacingOccurrences(of: "(Official Video)", with: "", options: .caseInsensitive)
                .replacingOccurrences(of: "(Official Audio)", with: "", options: .caseInsensitive)
                .replacingOccurrences(of: "[Official Music Video]", with: "", options: .caseInsensitive)
            let tracks = await searchDeezerTracks(clean)
            if !tracks.isEmpty { return (tracks, []) }
            return (await searchAppleTracks(clean), [])
        }
        return ([], [])
    }

    // MARK: - Provider Implementations

    private func searchDeezerTracks(_ q: String) async -> [SonovaTrack] {
        guard let enc = q.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed),
              let url = URL(string: "https://api.deezer.com/search/track?q=\(enc)&limit=25"),
              let data = try? await fetch(url),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let rows = json["data"] as? [[String: Any]] else { return [] }
        return rows.compactMap(parseDeezerTrack)
    }

    private func searchDeezerArtists(_ q: String) async -> [SonovaArtist] {
        guard let enc = q.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed),
              let url = URL(string: "https://api.deezer.com/search/artist?q=\(enc)&limit=12"),
              let data = try? await fetch(url),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let rows = json["data"] as? [[String: Any]] else { return [] }
        return rows.compactMap(parseDeezerArtist)
            .sorted { ($0.fans ?? 0) > ($1.fans ?? 0) }
    }

    private func searchDeezerAlbums(_ q: String) async -> [SonovaAlbum] {
        guard let enc = q.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed),
              let url = URL(string: "https://api.deezer.com/search/album?q=\(enc)&limit=15"),
              let data = try? await fetch(url),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let rows = json["data"] as? [[String: Any]] else { return [] }
        return rows.compactMap { row in
            guard let id = row["id"] else { return nil }
            let artistObj = row["artist"] as? [String: Any]
            return SonovaAlbum(
                id: "dz_al_\(id)",
                title: row["title"] as? String ?? "Album",
                artist: artistObj?["name"] as? String ?? "Unknown",
                artworkURL: (row["cover_big"] as? String) ?? (row["cover_medium"] as? String),
                trackCount: row["nb_tracks"] as? Int,
                source: "Deezer"
            )
        }
    }

    private func searchDeezerPlaylists(_ q: String) async -> [SonovaPlaylist] {
        guard let enc = q.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed),
              let url = URL(string: "https://api.deezer.com/search/playlist?q=\(enc)&limit=12"),
              let data = try? await fetch(url),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let rows = json["data"] as? [[String: Any]] else { return [] }
        return rows.compactMap { row in
            guard let id = row["id"] else { return nil }
            let count = row["nb_tracks"] as? Int ?? 0
            return SonovaPlaylist(
                id: "dz_pl_\(id)",
                title: row["title"] as? String ?? "Playlist",
                subtitle: count > 0 ? "\(count) tracks · Deezer" : "Deezer",
                artworkURL: (row["picture_big"] as? String) ?? (row["picture_medium"] as? String),
                tracks: [],
                isUserCreated: false,
                isRemoteCollection: true
            )
        }
    }

    private func searchAppleTracks(_ q: String) async -> [SonovaTrack] {
        guard let enc = q.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed),
              let url = URL(string: "https://itunes.apple.com/search?entity=song&limit=20&term=\(enc)"),
              let data = try? await fetch(url),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let rows = json["results"] as? [[String: Any]] else { return [] }
        return rows.compactMap { row in
            guard let tid = row["trackId"] as? Int,
                  let title = row["trackName"] as? String else { return nil }
            let art = (row["artworkUrl100"] as? String)?
                .replacingOccurrences(of: "100x100bb", with: "600x600bb")
            let ms = row["trackTimeMillis"] as? Int ?? 0
            return SonovaTrack(
                id: "ap_\(tid)",
                title: title,
                artist: row["artistName"] as? String ?? "Unknown",
                album: row["collectionName"] as? String,
                durationSec: ms / 1000,
                artworkURL: art,
                previewURL: row["previewUrl"] as? String,
                sourceLabel: "Apple Music"
            )
        }
    }

    private func searchAudiusTracks(_ q: String) async -> [SonovaTrack] {
        guard let enc = q.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed),
              let url = URL(string: "https://discoveryprovider.audius.co/v1/tracks/search?query=\(enc)&app_name=Sonova"),
              let data = try? await fetch(url),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let rows = json["data"] as? [[String: Any]] else { return [] }
        return rows.prefix(15).compactMap { row in
            guard let id = row["id"] as? String,
                  let title = row["title"] as? String else { return nil }
            let user = row["user"] as? [String: Any]
            let artwork = (row["artwork"] as? [String: Any])?["480x480"] as? String
            return SonovaTrack(
                id: "au_\(id)",
                title: title,
                artist: user?["name"] as? String ?? "Audius Artist",
                durationSec: row["duration"] as? Int ?? 0,
                artworkURL: artwork,
                directStreamURL: "https://discoveryprovider.audius.co/v1/tracks/\(id)/stream?app_name=Sonova",
                sourceLabel: "Audius"
            )
        }
    }

    // MARK: - Parsers

    private func parseDeezerTrack(_ row: [String: Any]) -> SonovaTrack? {
        guard let id = row["id"], let title = row["title"] as? String else { return nil }
        let artistObj = row["artist"] as? [String: Any]
        let albumObj = row["album"] as? [String: Any]
        let artistId = artistObj?["id"].map { "dz_ar_\($0)" }
        let albumId = albumObj?["id"].map { "dz_al_\($0)" }
        let art = (albumObj?["cover_big"] as? String) ?? (albumObj?["cover_medium"] as? String) ?? (artistObj?["picture_medium"] as? String)
        return SonovaTrack(
            id: "dz_\(id)",
            title: title,
            artist: artistObj?["name"] as? String ?? "Unknown",
            artistId: artistId,
            album: albumObj?["title"] as? String,
            albumId: albumId,
            durationSec: row["duration"] as? Int ?? 0,
            artworkURL: art,
            previewURL: row["preview"] as? String,
            sourceLabel: "Deezer"
        )
    }

    private func parseDeezerArtist(_ row: [String: Any]) -> SonovaArtist? {
        guard let id = row["id"], let name = row["name"] as? String else { return nil }
        return SonovaArtist(
            id: "dz_ar_\(id)",
            name: name,
            artworkURL: (row["picture_big"] as? String) ?? (row["picture_medium"] as? String),
            fans: row["nb_fan"] as? Int,
            source: "Deezer"
        )
    }

    private func fetch(_ url: URL) async throws -> Data {
        var req = URLRequest(url: url)
        req.setValue("Mozilla/5.0 (iPhone; CPU iPhone OS 18_0 like Mac OS X)", forHTTPHeaderField: "User-Agent")
        let (data, resp) = try await session.data(for: req)
        guard let http = resp as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
            throw URLError(.badServerResponse)
        }
        return data
    }
}
