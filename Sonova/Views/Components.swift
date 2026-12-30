import SwiftUI

struct ArtworkView: View {
    let urlString: String?
    var size: CGFloat = 52
    var cornerRadius: CGFloat = 12
    var fallbackIcon: String = "music.note"
    var showRim: Bool = true
    @Environment(\.sonovaColors) private var colors

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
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
        .clipShape(shape)
        .overlay {
            if showRim {
                shape.strokeBorder(
                    LinearGradient(
                        colors: [Color.white.opacity(colors.isDark ? 0.22 : 0.65), .clear, colors.primary.opacity(0.16)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 0.75
                )
            }
        }
    }

    private var placeholder: some View {
        ZStack {
            LinearGradient(
                colors: [colors.surfaceElevated, colors.primary.opacity(0.24)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            Image(systemName: fallbackIcon)
                .font(.system(size: size * 0.36, weight: .semibold))
                .foregroundStyle(colors.primary.opacity(0.9))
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
            ZStack {
                ArtworkView(urlString: track.artworkURL, size: 50, cornerRadius: 11, fallbackIcon: track.isRadioStream ? "radio" : "music.note")
                if isCurrent {
                    RoundedRectangle(cornerRadius: 11, style: .continuous)
                        .fill(Color.black.opacity(0.42))
                        .frame(width: 50, height: 50)
                    SonovaEqualizerBars(isPlaying: player.isPlaying, color: colors.primary, height: 18)
                }
            }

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
                            .background(colors.primary.opacity(0.20))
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
                            .foregroundStyle(colors.onSurfaceMuted.opacity(0.9))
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
        .padding(.horizontal, 10)
        .padding(.vertical, 7)
        .background {
            if isCurrent {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(colors.primary.opacity(colors.isDark ? 0.14 : 0.12))
            }
        }
        .contentShape(Rectangle())
        .onTapGesture {
            player.playTrack(track, in: queueContext)
        }
    }
}

/// Native Liquid Glass tab-bar accessory for iOS 26.1+ (fuses straight into the system glass bar).
@available(iOS 26.1, *)
struct GlassTabMiniPlayer: View {
    @Environment(\.tabViewBottomAccessoryPlacement) private var placement
    @Environment(PlayerEngine.self) private var player
    @Environment(\.sonovaColors) private var colors

    var body: some View {
        if let track = player.currentTrack {
            let isCompact = (placement == .inline)
            HStack(spacing: isCompact ? 8 : 10) {
                ArtworkView(urlString: track.artworkURL, size: isCompact ? 28 : 36, cornerRadius: isCompact ? 6 : 8, fallbackIcon: track.isRadioStream ? "radio" : "music.note")
                VStack(alignment: .leading, spacing: 1) {
                    Text(player.liveRadioTitle.isEmpty ? track.title : player.liveRadioTitle)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(colors.onSurface)
                        .lineLimit(1)
                    if !isCompact {
                        Text(player.isResolving ? "Resolving..." : (player.liveRadioTitle.isEmpty ? track.artist : track.title))
                            .font(.caption2)
                            .foregroundStyle(colors.onSurfaceMuted)
                            .lineLimit(1)
                    }
                }
                Spacer(minLength: 4)
                if player.isResolving {
                    ProgressView().controlSize(.small).tint(colors.primary)
                } else {
                    Button { player.togglePlayPause() } label: {
                        Image(systemName: player.isPlaying ? "pause.fill" : "play.fill")
                            .font(isCompact ? .subheadline.weight(.semibold) : .body.weight(.semibold))
                            .foregroundStyle(colors.primary)
                            .frame(width: 30, height: 30)
                    }
                    .buttonStyle(.plain)
                }
                if !isCompact {
                    Button { player.next() } label: {
                        Image(systemName: "forward.fill")
                            .font(.subheadline)
                            .foregroundStyle(colors.onSurface)
                            .frame(width: 28, height: 30)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 12)
            .contentShape(Rectangle())
            .onTapGesture { player.showFullPlayer = true }
            .contextMenu {
                Button("Stop", systemImage: "stop.fill") { player.stop() }
            }
        }
    }
}

/// Floating Liquid Glass mini-player pill for iOS 17–25 fallback.
struct MiniPlayerBar: View {
    @Environment(PlayerEngine.self) private var player
    @Environment(\.sonovaColors) private var colors

    var body: some View {
        if let track = player.currentTrack {
            VStack(spacing: 0) {
                HStack(spacing: 12) {
                    ArtworkView(urlString: track.artworkURL, size: 42, cornerRadius: 10, fallbackIcon: track.isRadioStream ? "radio" : "music.note")
                    VStack(alignment: .leading, spacing: 2) {
                        Text(player.liveRadioTitle.isEmpty ? track.title : player.liveRadioTitle)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(colors.onSurface)
                            .lineLimit(1)
                        HStack(spacing: 5) {
                            if player.isPlaying && !player.isResolving {
                                SonovaEqualizerBars(isPlaying: true, color: colors.primary, height: 10)
                            }
                            Text(player.isResolving ? "Resolving stream..." : (player.liveRadioTitle.isEmpty ? track.artist : track.title))
                                .font(.caption)
                                .foregroundStyle(colors.onSurfaceMuted)
                                .lineLimit(1)
                        }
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
                .padding(.vertical, 9)

                if !track.isRadioStream && player.duration > 0 {
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule().fill(colors.onSurface.opacity(0.08))
                            Capsule()
                                .fill(LinearGradient(colors: [colors.primary, colors.secondary], startPoint: .leading, endPoint: .trailing))
                                .frame(width: geo.size.width * min(1, max(0, player.currentTime / player.duration)))
                        }
                    }
                    .frame(height: 2.5)
                    .padding(.horizontal, 12)
                    .padding(.bottom, 4)
                }
            }
            .sonovaGlass(in: RoundedRectangle(cornerRadius: 22, style: .continuous), colors: colors, interactive: true, elevated: true)
            .onTapGesture { player.showFullPlayer = true }
        }
    }
}

/// Custom tactile Liquid Glass segmented switcher used inside FullPlayer and Radio.
struct SonovaGlassSegmented: View {
    let options: [String]
    @Binding var selection: Int
    @Environment(\.sonovaColors) private var colors
    @Namespace private var ns

    var body: some View {
        HStack(spacing: 4) {
            ForEach(Array(options.enumerated()), id: \.offset) { idx, title in
                let isSelected = (selection == idx)
                Button {
                    withAnimation(.spring(response: 0.34, dampingFraction: 0.78)) {
                        selection = idx
                    }
                } label: {
                    Text(title)
                        .font(.caption.weight(isSelected ? .bold : .semibold))
                        .foregroundStyle(isSelected ? colors.background : colors.onSurface.opacity(0.82))
                        .lineLimit(1)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                        .background {
                            if isSelected {
                                Capsule()
                                    .fill(LinearGradient(colors: [colors.primary, colors.secondary], startPoint: .topLeading, endPoint: .bottomTrailing))
                                    .matchedGeometryEffect(id: "seg", in: ns)
                            }
                        }
                }
                .buttonStyle(.plain)
            }
        }
        .padding(4)
        .sonovaGlass(in: Capsule(), colors: colors, interactive: false)
    }
}
