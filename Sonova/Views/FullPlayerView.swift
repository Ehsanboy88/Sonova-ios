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
        guard let track = player.currentTrack else { return AnyView(EmptyView()) }

        return AnyView(
            VStack(spacing: 16) {
                // Grabber + source badge
                HStack {
                    Button { dismiss() } label: {
                        Image(systemName: "chevron.down").font(.title3.weight(.semibold)).foregroundStyle(colors.onSurface)
                    }
                    Spacer()
                    if !player.activeSourceBadge.isEmpty {
                        Text(player.activeSourceBadge)
                            .font(.caption2.weight(.bold))
                            .padding(.horizontal, 10).padding(.vertical, 4)
                            .background(player.isPreviewPlaying ? Color.orange.opacity(0.22) : colors.primary.opacity(0.18))
                            .foregroundStyle(player.isPreviewPlaying ? .orange : colors.primary)
                            .clipShape(Capsule())
                    }
                    Spacer()
                    Button { showEQ = true } label: {
                        Image(systemName: "slider.vertical.3").font(.title3).foregroundStyle(colors.primary)
                    }
                }
                .padding(.horizontal)
                .padding(.top, 10)

                // View mode switcher (Player / Lyrics / Queue)
                Picker("", selection: $panel) {
                    Text(l.isFa ? "پخش" : "Player").tag(0)
                    Text(l.lyrics).tag(1)
                    Text("\(l.queue) (\(player.queue.count))").tag(2)
                }
                .pickerStyle(.segmented)
                .padding(.horizontal)

                if panel == 0 {
                    Spacer(minLength: 4)
                    ArtworkView(urlString: track.artworkURL, size: 280, cornerRadius: 24, fallbackIcon: track.isRadioStream ? "radio" : "music.note")
                        .shadow(color: colors.primary.opacity(0.25), radius: 28, y: 12)
                    Spacer(minLength: 4)
                } else if panel == 1 {
                    lyricsView
                } else {
                    queueView
                }

                // Track info + Favorite
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(player.liveRadioTitle.isEmpty ? track.title : player.liveRadioTitle)
                            .font(.title3.bold()).foregroundStyle(colors.onSurface).lineLimit(1)
                        Text(player.liveRadioTitle.isEmpty ? track.artist : track.title)
                            .font(.subheadline).foregroundStyle(colors.onSurfaceMuted).lineLimit(1)
                    }
                    Spacer()
                    Button { library.toggleFavorite(track) } label: {
                        Image(systemName: library.isFavorite(track) ? "heart.fill" : "heart")
                            .font(.title2).foregroundStyle(library.isFavorite(track) ? colors.primary : colors.onSurfaceMuted)
                    }
                }
                .padding(.horizontal)

                if let err = player.errorBanner {
                    Text(err).font(.caption).foregroundStyle(.orange).padding(.horizontal)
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

                // Transport buttons
                HStack(spacing: 26) {
                    Button { player.isShuffle.toggle() } label: {
                        Image(systemName: "shuffle")
                            .font(.title3).foregroundStyle(player.isShuffle ? colors.primary : colors.onSurfaceMuted)
                    }
                    Button { player.previous() } label: {
                        Image(systemName: "backward.fill").font(.title2).foregroundStyle(colors.onSurface)
                    }
                    Button { player.togglePlayPause() } label: {
                        ZStack {
                            Circle().fill(colors.primary).frame(width: 68, height: 68)
                            if player.isResolving {
                                ProgressView().tint(colors.background)
                            } else {
                                Image(systemName: player.isPlaying ? "pause.fill" : "play.fill")
                                    .font(.title).foregroundStyle(colors.background)
                            }
                        }
                    }
                    Button { player.next() } label: {
                        Image(systemName: "forward.fill").font(.title2).foregroundStyle(colors.onSurface)
                    }
                    Button { player.repeatMode = player.repeatMode.next } label: {
                        Image(systemName: player.repeatMode.iconName)
                            .font(.title3).foregroundStyle(player.repeatMode == .off ? colors.onSurfaceMuted : colors.primary)
                    }
                }
                .padding(.vertical, 4)

                // Utility row: Speed · Sleep Timer · Radio Seed · Download
                HStack {
                    Menu {
                        ForEach([Float(0.75), 1.0, 1.25, 1.5, 2.0], id: \.self) { r in
                            Button("\(String(format: "%.2g", r))×") { player.setRate(r) }
                        }
                    } label: {
                        Label("\(String(format: "%.2g", player.playbackRate))×", systemImage: "speedometer")
                            .font(.caption.weight(.semibold))
                    }
                    Spacer()
                    Menu {
                        Button("Off") { player.setSleepTimer(minutes: 0) }
                        ForEach([10, 15, 30, 45, 60], id: \.self) { m in
                            Button("\(m) min") { player.setSleepTimer(minutes: m) }
                        }
                    } label: {
                        Label(
                            player.sleepTimerRemaining > 0 ? "\(player.sleepTimerRemaining / 60):\(String(format: "%02d", player.sleepTimerRemaining % 60))" : l.sleepTimer,
                            systemImage: "moon.zzz"
                        ).font(.caption.weight(.semibold))
                    }
                    Spacer()
                    if !track.isRadioStream {
                        Button {
                            DownloadManager.shared.enqueue(track, maxKbps: library.qualityCap.rawValue)
                        } label: {
                            Image(systemName: track.isOfflineAvailable ? "checkmark.circle.fill" : "arrow.down.circle")
                                .font(.title3)
                        }
                    }
                }
                .foregroundStyle(colors.onSurfaceMuted)
                .padding(.horizontal, 24)
                .padding(.bottom, 16)
            }
            .background(
                LinearGradient(colors: [colors.surfaceElevated, colors.background], startPoint: .top, endPoint: .bottom)
                    .ignoresSafeArea()
            )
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
                    }
                    .navigationTitle(l.equalizer)
                    .toolbar { Button("Done") { showEQ = false } }
                }
            }
        )
    }

    private var lyricsView: some View {
        ScrollView {
            if player.lyrics.isEmpty {
                Text(library.language == .fa ? "متن آهنگ پیدا نشد" : "No lyrics available")
                    .foregroundStyle(colors.onSurfaceMuted)
                    .padding(.top, 80)
            } else {
                LazyVStack(alignment: .center, spacing: 14) {
                    ForEach(Array(player.lyrics.enumerated()), id: \.element.id) { idx, line in
                        let isActive = isCurrentLyric(index: idx)
                        Text(line.text)
                            .font(isActive ? .title3.bold() : .body)
                            .foregroundStyle(isActive ? colors.primary : colors.onSurfaceMuted)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal)
                            .onTapGesture {
                                if let t = line.timeSec { player.seek(to: t) }
                            }
                    }
                }
                .padding(.vertical, 20)
            }
        }
        .frame(maxHeight: 320)
    }

    private var queueView: some View {
        List {
            ForEach(Array(player.queue.enumerated()), id: \.offset) { idx, t in
                HStack {
                    VStack(alignment: .leading) {
                        Text(t.title).font(.subheadline.weight(idx == player.currentIndex ? .bold : .regular))
                            .foregroundStyle(idx == player.currentIndex ? colors.primary : colors.onSurface)
                        Text(t.artist).font(.caption).foregroundStyle(colors.onSurfaceMuted)
                    }
                    Spacer()
                }
                .contentShape(Rectangle())
                .onTapGesture { player.playTrack(t, in: player.queue) }
            }
            .onMove { src, dst in player.moveQueue(from: src, to: dst) }
            .onDelete { offsets in
                for i in offsets { player.removeFromQueue(at: i) }
            }
        }
        .listStyle(.plain)
        .frame(maxHeight: 320)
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
