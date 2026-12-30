import Foundation

actor RadioService {
    static let shared = RadioService()

    private let mirrors = [
        "de1.api.radio-browser.info",
        "nl1.api.radio-browser.info",
        "at1.api.radio-browser.info",
        "fi1.api.radio-browser.info"
    ]

    func fetchTopStations(tag: String? = nil, query: String? = nil, country: String? = nil, limit: Int = 40) async -> [SonovaTrack] {
        var comps = URLComponents()
        comps.path = "/json/stations/search"
        var items = [
            URLQueryItem(name: "limit", value: "\(limit)"),
            URLQueryItem(name: "hidebroken", value: "true"),
            URLQueryItem(name: "order", value: "clickcount"),
            URLQueryItem(name: "reverse", value: "true")
        ]
        if let q = query?.trimmingCharacters(in: .whitespacesAndNewlines), !q.isEmpty {
            items.append(URLQueryItem(name: "name", value: q))
        }
        if let t = tag?.trimmingCharacters(in: .whitespacesAndNewlines), !t.isEmpty, t != "All" {
            items.append(URLQueryItem(name: "tag", value: t.lowercased()))
        }
        if let c = country?.trimmingCharacters(in: .whitespacesAndNewlines), !c.isEmpty {
            items.append(URLQueryItem(name: "country", value: c))
        }
        comps.queryItems = items

        for host in mirrors {
            comps.scheme = "https"
            comps.host = host
            guard let url = comps.url else { continue }
            var req = URLRequest(url: url)
            req.timeoutInterval = 10
            req.setValue("Sonova-iOS/1.0.38", forHTTPHeaderField: "User-Agent")
            guard let (data, resp) = try? await URLSession.shared.data(for: req),
                  (resp as? HTTPURLResponse)?.statusCode == 200,
                  let rows = try? JSONSerialization.jsonObject(with: data) as? [[String: Any]] else { continue }

            let tracks = rows.compactMap { row -> SonovaTrack? in
                guard let id = row["stationuuid"] as? String,
                      let name = row["name"] as? String,
                      let stream = (row["url_resolved"] as? String) ?? (row["url"] as? String),
                      stream.hasPrefix("http") else { return nil }
                let favicon = (row["favicon"] as? String)?.trimmingCharacters(in: .whitespaces)
                let art = (favicon?.hasPrefix("https://") == true) ? favicon : nil
                let country = (row["country"] as? String)?.trimmingCharacters(in: .whitespaces)
                let tags = (row["tags"] as? String)?.trimmingCharacters(in: .whitespaces)
                let br = row["bitrate"] as? Int
                return SonovaTrack(
                    id: "rb_\(id)",
                    title: name.trimmingCharacters(in: .whitespacesAndNewlines),
                    artist: [country, tags?.split(separator: ",").first.map(String.init)].compactMap { $0 }.filter { !$0.isEmpty }.joined(separator: " · "),
                    durationSec: 0,
                    artworkURL: art,
                    directStreamURL: stream,
                    sourceLabel: "Live Radio",
                    isRadioStream: true,
                    radioCountry: country,
                    radioTags: tags,
                    bitrateKbps: (br ?? 0) > 0 ? br : nil
                )
            }
            if !tracks.isEmpty { return tracks }
        }
        return []
    }
}
