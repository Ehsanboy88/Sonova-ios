import SwiftUI

struct HomeView: View {
    @Binding var selectedTab: TabRoute
    @Environment(LibraryStore.self) private var library
    @Environment(PlayerEngine.self) private var player
    @Environment(\.sonovaColors) private var colors

    @State private var trending: [SonovaTrack] = []
    @State private var playlists: [SonovaPlaylist] = []
    @State private var albums: [SonovaAlbum] = []
    @State private var isLoading = false

    var body: some View {
        let l = L10n(lang: library.language)
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                // Brand Header
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Sonova")
                            .font(.largeTitle.bold())
                            .foregroundStyle(colors.primary)
                        Text(l.isFa ? "جستجو · دانلود · پخش · رادیو زنده" : "Search · Download · Listen · Radio")
                            .font(.caption)
                            .foregroundStyle(colors.onSurfaceMuted)
                    }
                    Spacer()
                    Button { selectedTab = .search } label: {
                        Image(systemName: "magnifyingglass")
                            .font(.headline)
                            .foregroundStyle(colors.onSurface)
                            .frame(width: 40, height: 40)
                            .background(colors.surfaceElevated)
                            .clipShape(Circle())
                    }
                }
                .padding(.horizontal)

                // Quick action pills
                HStack(spacing: 10) {
                    quickPill(title: l.radio, icon: "dot.radiowaves.left.and.right") { selectedTab = .radio }
                    quickPill(title: l.shuffleAll, icon: "shuffle") {
                        let pool = library.allLocalTracks.isEmpty ? trending : library.allLocalTracks
                        if let first = pool.shuffled().first {
                            player.isShuffle = true
                            player.playTrack(first, in: pool)
                        }
                    }
                }
                .padding(.horizontal)

                // Recently Played
                if !library.recentlyPlayed.isEmpty {
                    VStack(alignment: .leading, spacing: 10) {
                        Text(l.recentlyPlayed).font(.title3.bold()).foregroundStyle(colors.onSurface).padding(.horizontal)
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 14) {
                                ForEach(library.recentlyPlayed.prefix(12)) { track in
                                    VStack(alignment: .leading, spacing: 6) {
                                        ArtworkView(urlString: track.artworkURL, size: 112, cornerRadius: 14, fallbackIcon: track.isRadioStream ? "radio" : "music.note")
                                        Text(track.title).font(.caption.weight(.semibold)).foregroundStyle(colors.onSurface).lineLimit(1)
                                        Text(track.artist).font(.caption2).foregroundStyle(colors.onSurfaceMuted).lineLimit(1)
                                    }
                                    .frame(width: 112)
                                    .onTapGesture { player.playTrack(track, in: library.recentlyPlayed) }
                                }
                            }
                            .padding(.horizontal)
                        }
                    }
                }

                // Official Editorial Playlists
                if !playlists.isEmpty {
                    VStack(alignment: .leading, spacing: 10) {
                        Text(l.explorePlaylists).font(.title3.bold()).foregroundStyle(colors.onSurface).padding(.horizontal)
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 14) {
                                ForEach(playlists) { pl in
                                    NavigationLink {
                                        PlaylistDetailView(playlist: pl)
                                    } label: {
                                        VStack(alignment: .leading, spacing: 6) {
                                            ArtworkView(urlString: pl.artworkURL, size: 136, cornerRadius: 14)
                                            Text(pl.title).font(.subheadline.weight(.semibold)).foregroundStyle(colors.onSurface).lineLimit(1)
                                            Text(pl.subtitle ?? "Deezer").font(.caption2).foregroundStyle(colors.onSurfaceMuted).lineLimit(1)
                                        }
                                        .frame(width: 136)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                            .padding(.horizontal)
                        }
                    }
                }

                // New Releases / Top Albums
                if !albums.isEmpty {
                    VStack(alignment: .leading, spacing: 10) {
                        Text(l.newReleases).font(.title3.bold()).foregroundStyle(colors.onSurface).padding(.horizontal)
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 14) {
                                ForEach(albums) { al in
                                    NavigationLink {
                                        AlbumDetailView(album: al)
                                    } label: {
                                        VStack(alignment: .leading, spacing: 6) {
                                            ArtworkView(urlString: al.artworkURL, size: 124, cornerRadius: 14)
                                            Text(al.title).font(.caption.weight(.semibold)).foregroundStyle(colors.onSurface).lineLimit(1)
                                            Text(al.artist).font(.caption2).foregroundStyle(colors.onSurfaceMuted).lineLimit(1)
                                        }
                                        .frame(width: 124)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                            .padding(.horizontal)
                        }
                    }
                }

                // Trending Chart
                VStack(alignment: .leading, spacing: 8) {
                    Text(l.trending).font(.title3.bold()).foregroundStyle(colors.onSurface).padding(.horizontal)
                    if isLoading && trending.isEmpty {
                        ProgressView().frame(maxWidth: .infinity).padding()
                    } else {
                        LazyVStack(spacing: 0) {
                            ForEach(trending) { track in
                                TrackRow(track: track, queueContext: trending)
                                    .padding(.horizontal)
                            }
                        }
                    }
                }
            }
            .padding(.top, 8)
            .padding(.bottom, 130)
        }
        .background(colors.background.ignoresSafeArea())
        .refreshable { await loadHome() }
        .task { if trending.isEmpty { await loadHome() } }
    }

    private func quickPill(title: String, icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 8) {
                Image(systemName: icon).foregroundStyle(colors.primary)
                Text(title).font(.subheadline.weight(.semibold)).foregroundStyle(colors.onSurface)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
            .background(colors.surfaceElevated)
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    private func loadHome() async {
        isLoading = true
        async let t = MusicCatalogService.shared.fetchTrendingTracks()
        async let p = MusicCatalogService.shared.fetchFeaturedPlaylists()
        async let a = MusicCatalogService.shared.fetchTopAlbums()
        let (tr, pl, al) = await (t, p, a)
        trending = tr
        playlists = pl
        albums = al
        isLoading = false
    }
}
