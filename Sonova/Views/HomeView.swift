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
                // Brand Header with floating glass buttons
                HStack(alignment: .center) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text("Sonova")
                            .font(.system(size: 36, weight: .bold, design: .rounded))
                            .foregroundStyle(
                                LinearGradient(
                                    colors: [colors.primary, colors.secondary, colors.tertiary],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            )
                        Text(l.isFa ? "جستجو · دانلود · پخش · رادیو زنده" : "Search · Download · Listen · Live Radio")
                            .font(.caption.weight(.medium))
                            .foregroundStyle(colors.onSurfaceMuted)
                    }
                    Spacer()
                    HStack(spacing: 10) {
                        Button { selectedTab = .search } label: {
                            Image(systemName: "magnifyingglass")
                                .font(.body.weight(.semibold))
                                .foregroundStyle(colors.onSurface)
                                .frame(width: 42, height: 42)
                                .sonovaGlass(in: Circle(), colors: colors, interactive: true)
                        }
                        .buttonStyle(.plain)
                        Button { selectedTab = .settings } label: {
                            Image(systemName: "sparkles")
                                .font(.body.weight(.semibold))
                                .foregroundStyle(colors.primary)
                                .frame(width: 42, height: 42)
                                .sonovaGlass(in: Circle(), colors: colors, interactive: true, tint: colors.primary.opacity(0.18))
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal)

                // Hero Spotlight Card (Top Trending Track)
                if let hero = trending.first {
                    heroSpotlightCard(track: hero, l: l)
                        .padding(.horizontal)
                }

                // Floating Liquid Glass Quick Actions
                HStack(spacing: 10) {
                    quickPill(title: l.radio, icon: "dot.radiowaves.left.and.right", tint: colors.tertiary) {
                        selectedTab = .radio
                    }
                    quickPill(title: l.shuffleAll, icon: "shuffle", tint: colors.primary) {
                        let pool = library.allLocalTracks.isEmpty ? trending : library.allLocalTracks
                        if let first = pool.shuffled().first {
                            player.isShuffle = true
                            player.playTrack(first, in: pool)
                        }
                    }
                    quickPill(title: l.favorites, icon: "heart.fill", tint: colors.secondary) {
                        selectedTab = .library
                    }
                }
                .padding(.horizontal)

                // Recently Played
                if !library.recentlyPlayed.isEmpty {
                    VStack(alignment: .leading, spacing: 12) {
                        sectionHeader(l.recentlyPlayed, icon: "clock.fill")
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 14) {
                                ForEach(library.recentlyPlayed.prefix(12)) { track in
                                    VStack(alignment: .leading, spacing: 8) {
                                        ArtworkView(urlString: track.artworkURL, size: 120, cornerRadius: 16, fallbackIcon: track.isRadioStream ? "radio" : "music.note")
                                        VStack(alignment: .leading, spacing: 2) {
                                            Text(track.title).font(.caption.weight(.bold)).foregroundStyle(colors.onSurface).lineLimit(1)
                                            Text(track.artist).font(.caption2).foregroundStyle(colors.onSurfaceMuted).lineLimit(1)
                                        }
                                        .padding(.horizontal, 4)
                                    }
                                    .frame(width: 120)
                                    .padding(8)
                                    .sonovaFrostedPanel(colors: colors, cornerRadius: 20)
                                    .onTapGesture { player.playTrack(track, in: library.recentlyPlayed) }
                                }
                            }
                            .padding(.horizontal)
                        }
                    }
                }

                // Official Editorial Playlists
                if !playlists.isEmpty {
                    VStack(alignment: .leading, spacing: 12) {
                        sectionHeader(l.explorePlaylists, icon: "square.stack.fill")
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 14) {
                                ForEach(playlists) { pl in
                                    NavigationLink {
                                        PlaylistDetailView(playlist: pl)
                                    } label: {
                                        VStack(alignment: .leading, spacing: 8) {
                                            ArtworkView(urlString: pl.artworkURL, size: 142, cornerRadius: 16)
                                            VStack(alignment: .leading, spacing: 2) {
                                                Text(pl.title).font(.subheadline.weight(.bold)).foregroundStyle(colors.onSurface).lineLimit(1)
                                                Text(pl.subtitle ?? "Featured").font(.caption2).foregroundStyle(colors.onSurfaceMuted).lineLimit(1)
                                            }
                                            .padding(.horizontal, 4)
                                        }
                                        .frame(width: 142)
                                        .padding(8)
                                        .sonovaFrostedPanel(colors: colors, cornerRadius: 22)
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
                    VStack(alignment: .leading, spacing: 12) {
                        sectionHeader(l.newReleases, icon: "opticaldisc.fill")
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 14) {
                                ForEach(albums) { al in
                                    NavigationLink {
                                        AlbumDetailView(album: al)
                                    } label: {
                                        VStack(alignment: .leading, spacing: 8) {
                                            ArtworkView(urlString: al.artworkURL, size: 128, cornerRadius: 16)
                                            VStack(alignment: .leading, spacing: 2) {
                                                Text(al.title).font(.caption.weight(.bold)).foregroundStyle(colors.onSurface).lineLimit(1)
                                                Text(al.artist).font(.caption2).foregroundStyle(colors.onSurfaceMuted).lineLimit(1)
                                            }
                                            .padding(.horizontal, 4)
                                        }
                                        .frame(width: 128)
                                        .padding(8)
                                        .sonovaFrostedPanel(colors: colors, cornerRadius: 20)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                            .padding(.horizontal)
                        }
                    }
                }

                // Trending Chart inside frosted glass panel
                VStack(alignment: .leading, spacing: 10) {
                    sectionHeader(l.trending, icon: "flame.fill")
                    if isLoading && trending.isEmpty {
                        ProgressView().tint(colors.primary).frame(maxWidth: .infinity).padding(28)
                            .sonovaFrostedPanel(colors: colors, cornerRadius: 22)
                            .padding(.horizontal)
                    } else {
                        LazyVStack(spacing: 2) {
                            ForEach(trending) { track in
                                TrackRow(track: track, queueContext: trending)
                            }
                        }
                        .padding(8)
                        .sonovaFrostedPanel(colors: colors, cornerRadius: 24)
                        .padding(.horizontal)
                    }
                }
            }
            .padding(.top, 10)
            .padding(.bottom, 140)
        }
        .background(SonovaAmbientBackground())
        .refreshable { await loadHome() }
        .task { if trending.isEmpty { await loadHome() } }
    }

    private func heroSpotlightCard(track: SonovaTrack, l: L10n) -> some View {
        Button {
            player.playTrack(track, in: trending)
        } label: {
            HStack(spacing: 14) {
                ArtworkView(urlString: track.artworkURL, size: 88, cornerRadius: 18)
                    .shadow(color: colors.primary.opacity(0.32), radius: 14, y: 6)

                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 5) {
                        Image(systemName: "waveform")
                            .font(.caption2.weight(.bold))
                        Text(l.isFa ? "پیشنهاد داغ امروز" : "SPOTLIGHT #1")
                            .font(.system(size: 10, weight: .bold))
                            .tracking(0.8)
                    }
                    .foregroundStyle(colors.primary)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(colors.primary.opacity(0.16))
                    .clipShape(Capsule())

                    Text(track.title)
                        .font(.title3.weight(.bold))
                        .foregroundStyle(colors.onSurface)
                        .lineLimit(1)

                    Text(track.artist)
                        .font(.subheadline)
                        .foregroundStyle(colors.onSurfaceMuted)
                        .lineLimit(1)
                }

                Spacer(minLength: 4)

                ZStack {
                    Circle()
                        .fill(LinearGradient(colors: [colors.primary, colors.secondary], startPoint: .topLeading, endPoint: .bottomTrailing))
                        .frame(width: 44, height: 44)
                    Image(systemName: player.currentTrack?.id == track.id && player.isPlaying ? "pause.fill" : "play.fill")
                        .font(.body.weight(.bold))
                        .foregroundStyle(colors.background)
                }
                .shadow(color: colors.primary.opacity(0.35), radius: 10, y: 4)
            }
            .padding(14)
            .sonovaGlass(in: RoundedRectangle(cornerRadius: 26, style: .continuous), colors: colors, interactive: true, tint: colors.primary.opacity(colors.isDark ? 0.10 : 0.08), elevated: true)
        }
        .buttonStyle(.plain)
    }

    private func sectionHeader(_ title: String, icon: String) -> some View {
        HStack(spacing: 8) {
            Image(systemName: icon)
                .font(.subheadline.weight(.bold))
                .foregroundStyle(colors.primary)
            Text(title)
                .font(.title3.weight(.bold))
                .foregroundStyle(colors.onSurface)
        }
        .padding(.horizontal)
    }

    private func quickPill(title: String, icon: String, tint: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 6) {
                Image(systemName: icon)
                    .font(.body.weight(.semibold))
                    .foregroundStyle(tint)
                Text(title)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(colors.onSurface)
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
            .padding(.horizontal, 6)
            .sonovaGlass(in: RoundedRectangle(cornerRadius: 18, style: .continuous), colors: colors, interactive: true)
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
