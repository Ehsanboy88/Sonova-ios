import SwiftUI

struct ArtworkView: View {
    let urlString: String?
    var size: CGFloat = 52
    var cornerRadius: CGFloat = 10
    var fallbackIcon: String = "music.note"
    @Environment(\.sonovaColors) private var colors

    var body: some View {
        Group {
            if let s = urlString, let url = URL(string: s) {
                AsyncImage(url: url) { phase in
                    switch phase {
                    case .success(let image):
                        image.resizable().scaledToFill()
                    default:
                        placeholder
                    }
                }
            } else {
                placeholder
            }
        }
        .frame(width: size, height: size)
        .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
    }

    private var placeholder: some View {
        ZStack {
            colors.surfaceElevated
            Image(systemName: fallbackIcon)
                .font(.system(size: size * 0.36, weight: .semibold))
                .foregroundStyle(colors.primary.opacity(0.85))
        }
    }
}

struct TrackRow: View {
    let track: SonovaTrack
    var queueContext: [SonovaTrack]? = nil
    var showDownload: Bool = true
    @Environment(LibraryStore.self) private var library
    @Environment(PlayerEngine.self) private var player
    @Environment(DownloadManager.self) private var downloads
    @Environment(\.sonovaColors) private var colors

    var body: some View {
        let isCurrent = player.currentTrack?.id == track.id
        let isOffline = library.offlineCopy(of: track).isOfflineAvailable
        let activeJob = downloads.jobs.first(where: { $0.id == track.id && ($0.status == .queued || $0.status == .resolving || $0.status == .downloading) })

        HStack(spacing: 12) {
            ArtworkView(urlString: track.artworkURL, size: 50, cornerRadius: 10, fallbackIcon: track.isRadioStream ? "radio" : "music.note")

            VStack(alignment: .leading, spacing: 3) {
                Text(track.title)
                    .font(.subheadline.weight(isCurrent ? .bold : .semibold))
                    .foregroundStyle(isCurrent ? colors.primary : colors.onSurface)
                    .lineLimit(1)
                HStack(spacing: 6) {
                    if isOffline {
                        Image(systemName: "arrow.down.circle.fill")
                            .font(.caption2)
                            .foregroundStyle(colors.primary)
                    }
                    Text(track.artist)
                        .font(.caption)
                        .foregroundStyle(colors.onSurfaceMuted)
                        .lineLimit(1)
                    if track.isRadioStream {
                        Text("LIVE")
                            .font(.system(size: 9, weight: .bold))
                            .padding(.horizontal, 5)
                            .padding(.vertical, 1)
                            .background(colors.primary.opacity(0.18))
                            .foregroundStyle(colors.primary)
                            .clipShape(Capsule())
                    }
                }
            }
            Spacer(minLength: 8)

            if showDownload && !track.isRadioStream {
                if let job = activeJob {
                    ProgressView(value: job.status == .downloading ? job.progress : nil)
                        .progressViewStyle(.circular)
                        .frame(width: 24, height: 24)
                        .tint(colors.primary)
                } else if !isOffline {
                    Button {
                        downloads.enqueue(track, maxKbps: library.qualityCap.rawValue)
                    } label: {
                        Image(systemName: "arrow.down.to.line.circle")
                            .font(.title3)
                            .foregroundStyle(colors.onSurfaceMuted)
                    }
                    .buttonStyle(.plain)
                }
            }

            Menu {
                Button {
                    library.toggleFavorite(track)
                } label: {
                    Label(library.isFavorite(track) ? "Remove Favorite" : "Favorite", systemImage: library.isFavorite(track) ? "heart.slash" : "heart")
                }
                Button {
                    player.addToQueue(track)
                } label: {
                    Label("Add to Queue", systemImage: "text.badge.plus")
                }
                if !track.isRadioStream {
                    Button {
                        Task {
                            let queue = await MusicCatalogService.shared.buildRadioSeedQueue(from: track)
                            player.playTrack(track, in: [track] + queue)
                        }
                    } label: {
                        Label(L10n(lang: library.language).startRadio, systemImage: "dot.radiowaves.left.and.right")
                    }
                    if !library.playlists.isEmpty {
                        Menu("Add to Playlist") {
                            ForEach(library.playlists) { pl in
                                Button(pl.title) { library.addTrack(track, to: pl.id) }
                            }
                        }
                    }
                    if !isOffline {
                        Button {
                            downloads.enqueue(track, maxKbps: library.qualityCap.rawValue)
                        } label: {
                            Label("Download", systemImage: "arrow.down.circle")
                        }
                    }
                }
            } label: {
                Image(systemName: "ellipsis")
                    .font(.subheadline)
                    .foregroundStyle(colors.onSurfaceMuted)
                    .frame(width: 28, height: 28)
            }
            .buttonStyle(.plain)
        }
        .padding(.vertical, 6)
        .contentShape(Rectangle())
        .onTapGesture {
            player.playTrack(track, in: queueContext)
        }
    }
}

struct MiniPlayerBar: View {
    @Environment(PlayerEngine.self) private var player
    @Environment(\.sonovaColors) private var colors

    var body: some View {
        guard let track = player.currentTrack else { return AnyView(EmptyView()) }
        return AnyView(
            VStack(spacing: 0) {
                HStack(spacing: 12) {
                    ArtworkView(urlString: track.artworkURL, size: 42, cornerRadius: 8, fallbackIcon: track.isRadioStream ? "radio" : "music.note")
                    VStack(alignment: .leading, spacing: 2) {
                        Text(player.liveRadioTitle.isEmpty ? track.title : player.liveRadioTitle)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(colors.onSurface)
                            .lineLimit(1)
                        Text(player.isResolving ? "Resolving stream..." : (player.liveRadioTitle.isEmpty ? track.artist : track.title))
                            .font(.caption)
                            .foregroundStyle(colors.onSurfaceMuted)
                            .lineLimit(1)
                    }
                    Spacer()
                    if player.isResolving {
                        ProgressView().tint(colors.primary)
                    } else {
                        Button { player.togglePlayPause() } label: {
                            Image(systemName: player.isPlaying ? "pause.fill" : "play.fill")
                                .font(.title3)
                                .foregroundStyle(colors.primary)
                                .frame(width: 34, height: 34)
                        }
                        .buttonStyle(.plain)
                    }
                    Button { player.next() } label: {
                        Image(systemName: "forward.fill")
                            .font(.subheadline)
                            .foregroundStyle(colors.onSurface)
                            .frame(width: 30, height: 34)
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 8)

                if !track.isRadioStream && player.duration > 0 {
                    GeometryReader { geo in
                        Rectangle()
                            .fill(colors.primary)
                            .frame(width: geo.size.width * min(1, max(0, player.currentTime / player.duration)), height: 2)
                    }
                    .frame(height: 2)
                }
            }
            .background(.ultraThinMaterial)
            .background(colors.surface.opacity(0.92))
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(colors.primary.opacity(0.22), lineWidth: 1))
            .shadow(color: .black.opacity(0.32), radius: 14, y: 6)
            .onTapGesture { player.showFullPlayer = true }
        )
    }
}
