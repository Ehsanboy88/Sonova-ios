import SwiftUI

struct FullPlayerView: View {
    @Environment(LibraryStore.self) private var library
    @Environment(PlayerEngine.self) private var player
    @Environment(\.sonovaColors) private var colors
    @Environment(\.dismiss) private var dismiss

    @State private var panel: Int = 0 // 0 = Artwork, 1 = Lyrics, 2 = Queue
    @State private var showEQ = false

    var body: some View {
        let l = L10n(lang: library.language)
        if let track = player.currentTrack {
            ZStack {
                SonovaArtworkBackdrop(urlString: track.artworkURL)

                VStack(spacing: 16) {
                    // Top bar with floating glass controls
                    HStack {
                        Button { dismiss() } label: {
                            Image(systemName: "chevron.down")
                                .font(.body.weight(.bold))
                                .foregroundStyle(colors.onSurface)
                                .frame(width: 40, height: 40)
                                .sonovaGlass(in: Circle(), colors: colors, interactive: true)
                        }
                        .buttonStyle(.plain)

                        Spacer()

                        if !player.activeSourceBadge.isEmpty {
                            HStack(spacing: 6) {
                                if player.isPlaying && !player.isResolving {
                                    SonovaEqualizerBars(isPlaying: true, color: player.isPreviewPlaying ? .orange : colors.primary, height: 11)
                                }
                                Text(player.activeSourceBadge)
                                    .font(.caption2.weight(.bold))
                                    .foregroundStyle(player.isPreviewPlaying ? .orange : colors.primary)
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 7)
                            .sonovaGlass(
                                in: Capsule(),
                                colors: colors,
                                tint: (player.isPreviewPlaying ? Color.orange : colors.primary).opacity(0.16)
                            )
                        }

                        Spacer()

                        Button { showEQ = true } label: {
                            Image(systemName: "slider.vertical.3")
                                .font(.body.weight(.semibold))
                                .foregroundStyle(colors.primary)
                                .frame(width: 40, height: 40)
                                .sonovaGlass(in: Circle(), colors: colors, interactive: true)
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(.horizontal)
                    .padding(.top, 14)

                    // Liquid Glass mode switcher (Player / Lyrics / Queue)
                    SonovaGlassSegmented(
                        options: [l.isFa ? "پخش" : "Player", l.lyrics, "\(l.queue) (\(player.queue.count))"],
                        selection: $panel
                    )
                    .padding(.horizontal)

                    if panel == 0 {
                        Spacer(minLength: 4)
                        ArtworkView(
                            urlString: track.artworkURL,
                            size: 292,
                            cornerRadius: 28,
                            fallbackIcon: track.isRadioStream ? "radio" : "music.note"
                        )
                        .scaleEffect(player.isPlaying ? 1.0 : 0.93)
                        .shadow(color: colors.primary.opacity(player.isPlaying ? 0.34 : 0.14), radius: 34, y: 16)
                        .animation(.spring(response: 0.45, dampingFraction: 0.72), value: player.isPlaying)
                        Spacer(minLength: 4)
                    } else if panel == 1 {
                        lyricsView
                            .sonovaFrostedPanel(colors: colors, cornerRadius: 24)
                            .padding(.horizontal)
                    } else {
                        queueView
                            .sonovaFrostedPanel(colors: colors, cornerRadius: 24)
                            .padding(.horizontal)
                    }

                    // Track info + Favorite glass button
                    HStack(spacing: 12) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(player.liveRadioTitle.isEmpty ? track.title : player.liveRadioTitle)
                                .font(.title2.weight(.bold))
                                .foregroundStyle(colors.onSurface)
                                .lineLimit(1)
                            Text(player.liveRadioTitle.isEmpty ? track.artist : track.title)
                                .font(.subheadline.weight(.medium))
                                .foregroundStyle(colors.onSurfaceMuted)
                                .lineLimit(1)
                        }
                        Spacer()
                        Button { library.toggleFavorite(track) } label: {
                            Image(systemName: library.isFavorite(track) ? "heart.fill" : "heart")
                                .font(.title3.weight(.semibold))
                                .foregroundStyle(library.isFavorite(track) ? colors.primary : colors.onSurface)
                                .frame(width: 44, height: 44)
                                .sonovaGlass(
                                    in: Circle(),
                                    colors: colors,
                                    interactive: true,
                                    tint: library.isFavorite(track) ? colors.primary.opacity(0.22) : nil
                                )
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(.horizontal)

                    if let err = player.errorBanner {
                        Text(err)
                            .font(.caption.weight(.medium))
                            .foregroundStyle(.orange)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .sonovaFrostedPanel(colors: colors, cornerRadius: 12)
                            .padding(.horizontal)
                    }

                    // Scrubber
                    if !track.isRadioStream {
                        VStack(spacing: 4) {
                            Slider(
                                value: Binding(
                                    get: { min(player.currentTime, max(player.duration, 1)) },
                                    set: { player.seek(to: $0) }
                                ),
                                in: 0...max(player.duration, 1)
                            )
                            .tint(colors.primary)
                            HStack {
                                Text(formatTime(player.currentTime))
                                Spacer()
                                Text(formatTime(player.duration))
                            }
                            .font(.caption2.monospacedDigit())
                            .foregroundStyle(colors.onSurfaceMuted)
                        }
                        .padding(.horizontal)
                    }

                    // Transport controls inside floating glass deck
                    HStack(spacing: 22) {
                        Button { player.isShuffle.toggle() } label: {
                            Image(systemName: "shuffle")
                                .font(.body.weight(.semibold))
                                .foregroundStyle(player.isShuffle ? colors.primary : colors.onSurfaceMuted)
                                .frame(width: 36, height: 36)
                        }
                        .buttonStyle(.plain)

                        Button { player.previous() } label: {
                            Image(systemName: "backward.fill")
                                .font(.title2)
                                .foregroundStyle(colors.onSurface)
                                .frame(width: 42, height: 42)
                        }
                        .buttonStyle(.plain)

                        Button { player.togglePlayPause() } label: {
                            ZStack {
                                Circle()
                                    .fill(LinearGradient(colors: [colors.primary, colors.secondary], startPoint: .topLeading, endPoint: .bottomTrailing))
                                    .frame(width: 72, height: 72)
                                    .shadow(color: colors.primary.opacity(0.45), radius: 18, y: 8)
                                if player.isResolving {
                                    ProgressView().tint(colors.background)
                                } else {
                                    Image(systemName: player.isPlaying ? "pause.fill" : "play.fill")
                                        .font(.title.weight(.bold))
                                        .foregroundStyle(colors.background)
                                }
                            }
                        }
                        .buttonStyle(.plain)

                        Button { player.next() } label: {
                            Image(systemName: "forward.fill")
                                .font(.title2)
                                .foregroundStyle(colors.onSurface)
                                .frame(width: 42, height: 42)
                        }
                        .buttonStyle(.plain)

                        Button { player.repeatMode = player.repeatMode.next } label: {
                            Image(systemName: player.repeatMode.iconName)
                                .font(.body.weight(.semibold))
                                .foregroundStyle(player.repeatMode == .off ? colors.onSurfaceMuted : colors.primary)
                                .frame(width: 36, height: 36)
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(.horizontal, 18)
                    .padding(.vertical, 12)
                    .sonovaGlass(in: Capsule(), colors: colors, interactive: false, elevated: true)
                    .padding(.horizontal)

                    // Utility glass pills: Speed · Sleep Timer · Download
                    HStack(spacing: 10) {
                        Menu {
                            ForEach([Float(0.75), 1.0, 1.25, 1.5, 2.0], id: \.self) { r in
                                Button("\(String(format: "%.2g", r))×") { player.setRate(r) }
                            }
                        } label: {
                            Label("\(String(format: "%.2g", player.playbackRate))×", systemImage: "speedometer")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(colors.onSurface)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 10)
                                .sonovaGlass(in: Capsule(), colors: colors, interactive: true)
                        }

                        Menu {
                            Button("Off") { player.setSleepTimer(minutes: 0) }
                            ForEach([10, 15, 30, 45, 60], id: \.self) { m in
                                Button("\(m) min") { player.setSleepTimer(minutes: m) }
                            }
                        } label: {
                            Label(
                                player.sleepTimerRemaining > 0 ? "\(player.sleepTimerRemaining / 60):\(String(format: "%02d", player.sleepTimerRemaining % 60))" : l.sleepTimer,
                                systemImage: "moon.zzz.fill"
                            )
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(player.sleepTimerRemaining > 0 ? colors.primary : colors.onSurface)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                            .sonovaGlass(in: Capsule(), colors: colors, interactive: true)
                        }

                        if !track.isRadioStream {
                            Button {
                                DownloadManager.shared.enqueue(track, maxKbps: library.qualityCap.rawValue)
                            } label: {
                                Image(systemName: track.isOfflineAvailable ? "checkmark.circle.fill" : "arrow.down.circle")
                                    .font(.body.weight(.semibold))
                                    .foregroundStyle(track.isOfflineAvailable ? colors.primary : colors.onSurface)
                                    .frame(width: 44, height: 38)
                                    .sonovaGlass(in: Capsule(), colors: colors, interactive: true)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal)
                    .padding(.bottom, 20)
                }
            }
            .sheet(isPresented: $showEQ) {
                NavigationStack {
                    List {
                        Section(l.isFa ? "پریست‌های اکولایزر (روی فایل‌های دانلودی)" : "EQ Presets (active on offline files)") {
                            ForEach(EQPreset.allCases) { preset in
                                Button {
                                    player.applyEQ(preset)
                                } label: {
                                    HStack {
                                        Text(preset.displayName).foregroundStyle(colors.onSurface)
                                        Spacer()
                                        if library.eqPreset == preset {
                                            Image(systemName: "checkmark").foregroundStyle(colors.primary)
                                        }
                                    }
                                }
                            }
                        }
                        .listRowBackground(colors.surface.opacity(0.65))
                    }
                    .scrollContentBackground(.hidden)
                    .background(SonovaAmbientBackground())
                    .navigationTitle(l.equalizer)
                    .toolbar { Button("Done") { showEQ = false } }
                }
                .presentationDetents([.medium])
                .preferredColorScheme(colors.isDark ? .dark : .light)
                .tint(colors.primary)
            }
        }
    }

    private var lyricsView: some View {
        ScrollView {
            if player.lyrics.isEmpty {
                Text(library.language == .fa ? "متن آهنگ پیدا نشد" : "No lyrics available")
                    .foregroundStyle(colors.onSurfaceMuted)
                    .padding(.top, 90)
                    .frame(maxWidth: .infinity)
            } else {
                LazyVStack(alignment: .center, spacing: 14) {
                    ForEach(Array(player.lyrics.enumerated()), id: \.element.id) { idx, line in
                        let isActive = isCurrentLyric(index: idx)
                        Text(line.text)
                            .font(isActive ? .title3.weight(.bold) : .body)
                            .foregroundStyle(isActive ? colors.primary : colors.onSurfaceMuted)
                            .multilineTextAlignment(.center)
                            .scaleEffect(isActive ? 1.04 : 1.0)
                            .padding(.horizontal)
                            .animation(.easeOut(duration: 0.2), value: isActive)
                            .onTapGesture {
                                if let t = line.timeSec { player.seek(to: t) }
                            }
                    }
                }
                .padding(.vertical, 22)
            }
        }
        .frame(maxHeight: 330)
    }

    private var queueView: some View {
        List {
            ForEach(Array(player.queue.enumerated()), id: \.offset) { idx, t in
                HStack(spacing: 10) {
                    if idx == player.currentIndex {
                        SonovaEqualizerBars(isPlaying: player.isPlaying, color: colors.primary, height: 14)
                    }
                    VStack(alignment: .leading) {
                        Text(t.title).font(.subheadline.weight(idx == player.currentIndex ? .bold : .regular))
                            .foregroundStyle(idx == player.currentIndex ? colors.primary : colors.onSurface)
                        Text(t.artist).font(.caption).foregroundStyle(colors.onSurfaceMuted)
                    }
                    Spacer()
                }
                .listRowBackground(Color.clear)
                .contentShape(Rectangle())
                .onTapGesture { player.playTrack(t, in: player.queue) }
            }
            .onMove { src, dst in player.moveQueue(from: src, to: dst) }
            .onDelete { offsets in
                for i in offsets { player.removeFromQueue(at: i) }
            }
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .frame(maxHeight: 330)
        .environment(\.editMode, .constant(.active))
    }

    private func isCurrentLyric(index: Int) -> Bool {
        guard let t = player.lyrics[index].timeSec else { return false }
        let nextT = (index + 1 < player.lyrics.count) ? (player.lyrics[index + 1].timeSec ?? Double.greatestFiniteMagnitude) : Double.greatestFiniteMagnitude
        return player.currentTime >= t && player.currentTime < nextT
    }

    private func formatTime(_ secs: Double) -> String {
        guard secs.isFinite && secs >= 0 else { return "0:00" }
        let total = Int(secs)
        return String(format: "%d:%02d", total / 60, total % 60)
    }
}
