import SwiftUI
import UIKit

struct SearchView: View {
    @Environment(LibraryStore.self) private var library
    @Environment(\.sonovaColors) private var colors

    @State private var query = ""
    @State private var category: SearchCategory = .all
    @State private var results = MusicCatalogService.SearchBundle()
    @State private var isSearching = false
    @State private var hasSearched = false

    var body: some View {
        let l = L10n(lang: library.language)
        VStack(spacing: 0) {
            // Floating Liquid Glass Search Box
            HStack(spacing: 10) {
                Image(systemName: "magnifyingglass").foregroundStyle(colors.primary)
                TextField(l.searchPlaceholder, text: $query)
                    .submitLabel(.search)
                    .autocorrectionDisabled()
                    .onSubmit { Task { await runSearch() } }
                if !query.isEmpty {
                    Button { query = ""; hasSearched = false; results = .init() } label: {
                        Image(systemName: "xmark.circle.fill").foregroundStyle(colors.onSurfaceMuted)
                    }
                }
                Button {
                    if let s = UIPasteboard.general.string {
                        query = s
                        Task { await runSearch() }
                    }
                } label: {
                    Image(systemName: "doc.on.clipboard")
                        .foregroundStyle(colors.primary)
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .sonovaGlass(in: Capsule(), colors: colors, interactive: true)
            .padding(.horizontal)
            .padding(.top, 8)

            // Filter chips
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(SearchCategory.allCases) { cat in
                        let selected = (category == cat)
                        Button {
                            category = cat
                        } label: {
                            Text(cat.label(library.language))
                                .font(.caption.weight(.semibold))
                                .padding(.horizontal, 14)
                                .padding(.vertical, 8)
                                .background(selected ? colors.primary : colors.surfaceElevated.opacity(0.65))
                                .foregroundStyle(selected ? colors.background : colors.onSurface)
                                .overlay(Capsule().strokeBorder(Color.white.opacity(selected ? 0 : 0.14), lineWidth: 0.7))
                                .clipShape(Capsule())
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal)
                .padding(.vertical, 10)
            }

            if isSearching {
                Spacer()
                ProgressView(l.loading).tint(colors.primary)
                Spacer()
            } else if !hasSearched {
                ScrollView {
                    VStack(alignment: .leading, spacing: 12) {
                        if !library.searchHistory.isEmpty {
                            Text(l.isFa ? "جستجوهای اخیر" : "Recent Searches")
                                .font(.headline)
                                .foregroundStyle(colors.onSurface)
                            VStack(spacing: 2) {
                                ForEach(library.searchHistory, id: \.self) { term in
                                    Button {
                                        query = term
                                        Task { await runSearch() }
                                    } label: {
                                        HStack {
                                            Image(systemName: "clock.arrow.circlepath").foregroundStyle(colors.primary)
                                            Text(term).foregroundStyle(colors.onSurface)
                                            Spacer()
                                            Image(systemName: "arrow.up.left").font(.caption2).foregroundStyle(colors.onSurfaceMuted)
                                        }
                                        .padding(.horizontal, 12)
                                        .padding(.vertical, 10)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                            .sonovaFrostedPanel(colors: colors, cornerRadius: 20)
                        } else {
                            VStack(spacing: 12) {
                                ZStack {
                                    Circle()
                                        .fill(colors.primary.opacity(0.16))
                                        .frame(width: 68, height: 68)
                                    Image(systemName: "link.badge.plus").font(.title).foregroundStyle(colors.primary)
                                }
                                Text(l.isFa ? "هر آهنگی رو سرچ کن یا لینک Spotify / Deezer / Apple / YouTube / SoundCloud پیست کن" : "Search across Deezer, Apple Music & Audius — or paste any Spotify, Deezer, Apple Music, YouTube or SoundCloud link.")
                                    .font(.subheadline)
                                    .foregroundStyle(colors.onSurfaceMuted)
                                    .multilineTextAlignment(.center)
                            }
                            .padding(24)
                            .frame(maxWidth: .infinity)
                            .sonovaFrostedPanel(colors: colors, cornerRadius: 24)
                            .padding(.top, 30)
                        }
                    }
                    .padding()
                }
            } else {
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 18) {
                        if (category == .all || category == .artists), !results.artists.isEmpty {
                            VStack(alignment: .leading, spacing: 10) {
                                Text(SearchCategory.artists.label(library.language)).font(.headline).padding(.horizontal)
                                ScrollView(.horizontal, showsIndicators: false) {
                                    HStack(spacing: 14) {
                                        ForEach(results.artists) { artist in
                                            NavigationLink {
                                                ArtistDetailView(artist: artist)
                                            } label: {
                                                VStack(spacing: 6) {
                                                    ArtworkView(urlString: artist.artworkURL, size: 78, cornerRadius: 39, fallbackIcon: "person.fill")
                                                    Text(artist.name).font(.caption.weight(.semibold)).foregroundStyle(colors.onSurface).lineLimit(1)
                                                }
                                                .frame(width: 82)
                                            }
                                            .buttonStyle(.plain)
                                        }
                                    }
                                    .padding(.horizontal)
                                }
                            }
                        }

                        if (category == .all || category == .songs), !results.tracks.isEmpty {
                            VStack(alignment: .leading, spacing: 8) {
                                Text(SearchCategory.songs.label(library.language)).font(.headline).padding(.horizontal)
                                VStack(spacing: 2) {
                                    ForEach(results.tracks) { track in
                                        TrackRow(track: track, queueContext: results.tracks)
                                    }
                                }
                                .padding(8)
                                .sonovaFrostedPanel(colors: colors, cornerRadius: 22)
                                .padding(.horizontal)
                            }
                        }

                        if (category == .all || category == .albums), !results.albums.isEmpty {
                            VStack(alignment: .leading, spacing: 8) {
                                Text(SearchCategory.albums.label(library.language)).font(.headline).padding(.horizontal)
                                VStack(spacing: 4) {
                                    ForEach(results.albums) { album in
                                        NavigationLink {
                                            AlbumDetailView(album: album)
                                        } label: {
                                            HStack(spacing: 12) {
                                                ArtworkView(urlString: album.artworkURL, size: 52, cornerRadius: 10)
                                                VStack(alignment: .leading, spacing: 2) {
                                                    Text(album.title).font(.subheadline.weight(.semibold)).foregroundStyle(colors.onSurface)
                                                    Text(album.artist).font(.caption).foregroundStyle(colors.onSurfaceMuted)
                                                }
                                                Spacer()
                                                Image(systemName: "chevron.right").font(.caption).foregroundStyle(colors.onSurfaceMuted)
                                            }
                                            .padding(.horizontal, 10)
                                            .padding(.vertical, 6)
                                        }
                                        .buttonStyle(.plain)
                                    }
                                }
                                .padding(6)
                                .sonovaFrostedPanel(colors: colors, cornerRadius: 22)
                                .padding(.horizontal)
                            }
                        }

                        if (category == .all || category == .playlists), !results.playlists.isEmpty {
                            VStack(alignment: .leading, spacing: 8) {
                                Text(SearchCategory.playlists.label(library.language)).font(.headline).padding(.horizontal)
                                VStack(spacing: 4) {
                                    ForEach(results.playlists) { pl in
                                        NavigationLink {
                                            PlaylistDetailView(playlist: pl)
                                        } label: {
                                            HStack(spacing: 12) {
                                                ArtworkView(urlString: pl.artworkURL, size: 52, cornerRadius: 10)
                                                VStack(alignment: .leading, spacing: 2) {
                                                    Text(pl.title).font(.subheadline.weight(.semibold)).foregroundStyle(colors.onSurface)
                                                    Text(pl.subtitle ?? "Playlist").font(.caption).foregroundStyle(colors.onSurfaceMuted)
                                                }
                                                Spacer()
                                                Image(systemName: "chevron.right").font(.caption).foregroundStyle(colors.onSurfaceMuted)
                                            }
                                            .padding(.horizontal, 10)
                                            .padding(.vertical, 6)
                                        }
                                        .buttonStyle(.plain)
                                    }
                                }
                                .padding(6)
                                .sonovaFrostedPanel(colors: colors, cornerRadius: 22)
                                .padding(.horizontal)
                            }
                        }

                        if results.tracks.isEmpty && results.artists.isEmpty && results.albums.isEmpty && results.playlists.isEmpty {
                            Text(l.noResults).foregroundStyle(colors.onSurfaceMuted).frame(maxWidth: .infinity).padding(.top, 40)
                        }
                    }
                    .padding(.bottom, 140)
                }
            }
        }
        .background(SonovaAmbientBackground())
        .navigationTitle(l.search)
        .navigationBarTitleDisplayMode(.inline)
    }

    private func runSearch() async {
        let q = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !q.isEmpty else { return }
        isSearching = true
        hasSearched = true
        if !q.lowercased().hasPrefix("http") { library.recordSearch(q) }
        results = await MusicCatalogService.shared.searchAll(query: q)
        isSearching = false
    }
}

struct ArtistDetailView: View {
    let artist: SonovaArtist
    @Environment(LibraryStore.self) private var library
    @Environment(PlayerEngine.self) private var player
    @Environment(DownloadManager.self) private var downloads
    @Environment(\.sonovaColors) private var colors

    @State private var topTracks: [SonovaTrack] = []
    @State private var albums: [SonovaAlbum] = []
    @State private var related: [SonovaArtist] = []
    @State private var isLoading = true

    var body: some View {
        let l = L10n(lang: library.language)
        ScrollView {
            VStack(spacing: 20) {
                ArtworkView(urlString: artist.artworkURL, size: 156, cornerRadius: 78, fallbackIcon: "person.fill")
                    .shadow(color: colors.primary.opacity(0.28), radius: 22, y: 10)
                    .padding(.top, 12)
                Text(artist.name).font(.title.bold()).foregroundStyle(colors.onSurface)

                if !topTracks.isEmpty {
                    HStack(spacing: 12) {
                        Button {
                            if let first = topTracks.first { player.playTrack(first, in: topTracks) }
                        } label: {
                            Label(l.isFa ? "پخش" : "Play", systemImage: "play.fill")
                                .font(.subheadline.bold())
                                .padding(.horizontal, 24).padding(.vertical, 11)
                                .background(colors.primary).foregroundStyle(colors.background)
                                .clipShape(Capsule())
                        }
                        Button {
                            downloads.enqueueBatch(topTracks, maxKbps: library.qualityCap.rawValue)
                        } label: {
                            Label(l.downloadAll, systemImage: "arrow.down.circle")
                                .font(.subheadline.weight(.semibold))
                                .padding(.horizontal, 18).padding(.vertical, 11)
                                .foregroundStyle(colors.onSurface)
                                .sonovaGlass(in: Capsule(), colors: colors, interactive: true)
                        }
                        .buttonStyle(.plain)
                    }
                }

                if isLoading { ProgressView().tint(colors.primary) }

                if !topTracks.isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        Text(l.isFa ? "آهنگ‌های برتر" : "Top Tracks").font(.headline).padding(.horizontal)
                        VStack(spacing: 2) {
                            ForEach(topTracks) { t in TrackRow(track: t, queueContext: topTracks) }
                        }
                        .padding(8)
                        .sonovaFrostedPanel(colors: colors, cornerRadius: 22)
                        .padding(.horizontal)
                    }
                }

                if !albums.isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        Text(SearchCategory.albums.label(library.language)).font(.headline).padding(.horizontal)
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 12) {
                                ForEach(albums) { al in
                                    NavigationLink { AlbumDetailView(album: al) } label: {
                                        VStack(alignment: .leading, spacing: 6) {
                                            ArtworkView(urlString: al.artworkURL, size: 112, cornerRadius: 14)
                                            Text(al.title).font(.caption.weight(.semibold)).foregroundStyle(colors.onSurface).lineLimit(1)
                                        }
                                        .frame(width: 112)
                                        .padding(6)
                                        .sonovaFrostedPanel(colors: colors, cornerRadius: 18)
                                    }.buttonStyle(.plain)
                                }
                            }.padding(.horizontal)
                        }
                    }
                }

                if !related.isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        Text(l.isFa ? "خواننده‌های مشابه" : "Similar Artists").font(.headline).padding(.horizontal)
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 14) {
                                ForEach(related) { rel in
                                    NavigationLink { ArtistDetailView(artist: rel) } label: {
                                        VStack(spacing: 6) {
                                            ArtworkView(urlString: rel.artworkURL, size: 74, cornerRadius: 37, fallbackIcon: "person.fill")
                                            Text(rel.name).font(.caption).foregroundStyle(colors.onSurface).lineLimit(1)
                                        }.frame(width: 80)
                                    }.buttonStyle(.plain)
                                }
                            }.padding(.horizontal)
                        }
                    }
                }
            }
            .padding(.bottom, 140)
        }
        .background(SonovaArtworkBackdrop(urlString: artist.artworkURL))
        .navigationTitle(artist.name)
        .navigationBarTitleDisplayMode(.inline)
        .task {
            let detail = await MusicCatalogService.shared.fetchArtistDetail(artistId: artist.id)
            topTracks = detail.top
            albums = detail.albums
            related = detail.related
            isLoading = false
        }
    }
}

struct AlbumDetailView: View {
    let album: SonovaAlbum
    @Environment(LibraryStore.self) private var library
    @Environment(PlayerEngine.self) private var player
    @Environment(DownloadManager.self) private var downloads
    @Environment(\.sonovaColors) private var colors

    @State private var tracks: [SonovaTrack] = []
    @State private var isLoading = true

    var body: some View {
        let l = L10n(lang: library.language)
        ScrollView {
            VStack(spacing: 16) {
                ArtworkView(urlString: album.artworkURL, size: 180, cornerRadius: 20)
                    .shadow(color: colors.primary.opacity(0.28), radius: 22, y: 10)
                    .padding(.top, 12)
                Text(album.title).font(.title2.bold()).foregroundStyle(colors.onSurface).multilineTextAlignment(.center)
                if !album.artist.isEmpty { Text(album.artist).font(.subheadline).foregroundStyle(colors.onSurfaceMuted) }

                if !tracks.isEmpty {
                    HStack(spacing: 12) {
                        Button {
                            if let f = tracks.first { player.playTrack(f, in: tracks) }
                        } label: {
                            Label(l.isFa ? "پخش" : "Play", systemImage: "play.fill")
                                .font(.subheadline.bold()).padding(.horizontal, 24).padding(.vertical, 11)
                                .background(colors.primary).foregroundStyle(colors.background).clipShape(Capsule())
                        }
                        Button { downloads.enqueueBatch(tracks, maxKbps: library.qualityCap.rawValue) } label: {
                            Label(l.downloadAll, systemImage: "arrow.down.circle")
                                .font(.subheadline.weight(.semibold)).padding(.horizontal, 18).padding(.vertical, 11)
                                .foregroundStyle(colors.onSurface)
                                .sonovaGlass(in: Capsule(), colors: colors, interactive: true)
                        }
                        .buttonStyle(.plain)
                    }
                }
                if isLoading { ProgressView().tint(colors.primary) }
                if !tracks.isEmpty {
                    LazyVStack(spacing: 2) {
                        ForEach(tracks) { t in TrackRow(track: t, queueContext: tracks) }
                    }
                    .padding(8)
                    .sonovaFrostedPanel(colors: colors, cornerRadius: 22)
                    .padding(.horizontal)
                }
            }
            .padding(.bottom, 140)
        }
        .background(SonovaArtworkBackdrop(urlString: album.artworkURL))
        .navigationBarTitleDisplayMode(.inline)
        .task {
            tracks = await MusicCatalogService.shared.fetchAlbumTracks(remoteId: album.id, fallbackArtwork: album.artworkURL)
            isLoading = false
        }
    }
}

struct PlaylistDetailView: View {
    let playlist: SonovaPlaylist
    @Environment(LibraryStore.self) private var library
    @Environment(PlayerEngine.self) private var player
    @Environment(DownloadManager.self) private var downloads
    @Environment(\.sonovaColors) private var colors

    @State private var tracks: [SonovaTrack] = []
    @State private var isLoading = false

    var body: some View {
        let l = L10n(lang: library.language)
        let activeTracks = playlist.isRemoteCollection ? tracks : playlist.tracks
        let art = playlist.artworkURL ?? activeTracks.first?.artworkURL
        ScrollView {
            VStack(spacing: 16) {
                ArtworkView(urlString: art, size: 180, cornerRadius: 20)
                    .shadow(color: colors.primary.opacity(0.28), radius: 22, y: 10)
                    .padding(.top, 12)
                Text(playlist.title).font(.title2.bold()).foregroundStyle(colors.onSurface).multilineTextAlignment(.center)
                if let sub = playlist.subtitle { Text(sub).font(.subheadline).foregroundStyle(colors.onSurfaceMuted) }

                if !activeTracks.isEmpty {
                    HStack(spacing: 10) {
                        Button {
                            if let f = activeTracks.first { player.playTrack(f, in: activeTracks) }
                        } label: {
                            Label(l.isFa ? "پخش" : "Play", systemImage: "play.fill")
                                .font(.subheadline.bold()).padding(.horizontal, 20).padding(.vertical, 11)
                                .background(colors.primary).foregroundStyle(colors.background).clipShape(Capsule())
                        }
                        Button { downloads.enqueueBatch(activeTracks, maxKbps: library.qualityCap.rawValue) } label: {
                            Label(l.downloadAll, systemImage: "arrow.down.circle")
                                .font(.subheadline.weight(.semibold)).padding(.horizontal, 14).padding(.vertical, 11)
                                .foregroundStyle(colors.onSurface)
                                .sonovaGlass(in: Capsule(), colors: colors, interactive: true)
                        }
                        .buttonStyle(.plain)
                        if let m3u = library.exportM3U(for: SonovaPlaylist(id: playlist.id, title: playlist.title, tracks: activeTracks)) {
                            ShareLink(item: m3u) {
                                Image(systemName: "square.and.arrow.up")
                                    .frame(width: 40, height: 40)
                                    .foregroundStyle(colors.primary)
                                    .sonovaGlass(in: Circle(), colors: colors, interactive: true)
                            }
                        }
                    }
                }
                if isLoading { ProgressView().tint(colors.primary) }
                if !activeTracks.isEmpty {
                    LazyVStack(spacing: 2) {
                        ForEach(activeTracks) { t in TrackRow(track: t, queueContext: activeTracks) }
                    }
                    .padding(8)
                    .sonovaFrostedPanel(colors: colors, cornerRadius: 22)
                    .padding(.horizontal)
                }
            }
            .padding(.bottom, 140)
        }
        .background(SonovaArtworkBackdrop(urlString: art))
        .navigationBarTitleDisplayMode(.inline)
        .task {
            if playlist.isRemoteCollection && tracks.isEmpty {
                isLoading = true
                tracks = await MusicCatalogService.shared.fetchPlaylistTracks(remoteId: playlist.id)
                isLoading = false
            }
        }
    }
}
