import SwiftUI
import UniformTypeIdentifiers

struct LibraryView: View {
    @Environment(LibraryStore.self) private var library
    @Environment(PlayerEngine.self) private var player
    @Environment(DownloadManager.self) private var downloads
    @Environment(\.sonovaColors) private var colors

    @State private var showImporter = false
    @State private var showCreatePlaylist = false
    @State private var newPlaylistName = ""
    @State private var showDuplicates = false
    @State private var showStats = false

    var body: some View {
        let l = L10n(lang: library.language)
        List {
            Section {
                Button {
                    let pool = library.allLocalTracks
                    if let first = pool.shuffled().first {
                        player.isShuffle = true
                        player.playTrack(first, in: pool)
                    }
                } label: {
                    HStack {
                        Image(systemName: "shuffle.circle.fill").font(.title).foregroundStyle(colors.primary)
                        VStack(alignment: .leading) {
                            Text(l.shuffleAll).font(.headline).foregroundStyle(colors.onSurface)
                            Text("\(library.allLocalTracks.count) tracks").font(.caption).foregroundStyle(colors.onSurfaceMuted)
                        }
                        Spacer()
                    }
                }

                Button { showImporter = true } label: {
                    Label(l.importFiles, systemImage: "folder.badge.plus").foregroundStyle(colors.primary)
                }

                Button { showCreatePlaylist = true } label: {
                    Label(l.isFa ? "ساخت پلی‌لیست جدید" : "New Playlist", systemImage: "plus.square.on.square").foregroundStyle(colors.onSurface)
                }

                Button { showDuplicates = true } label: {
                    Label("\(l.duplicates) (\(library.findDuplicates().count))", systemImage: "square.on.square.dashed").foregroundStyle(colors.onSurface)
                }

                Button { showStats = true } label: {
                    Label("\(l.stats) (\(library.totalPlays))", systemImage: "chart.bar.fill").foregroundStyle(colors.onSurface)
                }
            }
            .listRowBackground(colors.surface.opacity(colors.isDark ? 0.52 : 0.72))

            // Active / recent download jobs
            if !downloads.jobs.isEmpty {
                Section(l.isFa ? "صف دانلود" : "Download Queue") {
                    ForEach(downloads.jobs.prefix(10)) { job in
                        HStack(spacing: 10) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(job.track.title).font(.subheadline.weight(.semibold)).lineLimit(1)
                                Text(job.errorMessage ?? job.status.rawValue.capitalized)
                                    .font(.caption2)
                                    .foregroundStyle(job.status == .failed ? .red : colors.onSurfaceMuted)
                            }
                            Spacer()
                            if job.status == .downloading {
                                Text("\(Int(job.progress * 100))%").font(.caption.monospacedDigit()).foregroundStyle(colors.primary)
                            }
                            if job.status == .queued || job.status == .resolving || job.status == .downloading {
                                Button { downloads.cancel(job.id) } label: {
                                    Image(systemName: "xmark.circle").foregroundStyle(colors.onSurfaceMuted)
                                }.buttonStyle(.plain)
                            }
                        }
                    }
                    Button(l.isFa ? "پاک‌کردن تکمیل‌شده‌ها" : "Clear Finished") {
                        downloads.clearFinished()
                    }.font(.caption)
                }
                .listRowBackground(colors.surface.opacity(colors.isDark ? 0.52 : 0.72))
            }

            // Playlists
            if !library.playlists.isEmpty {
                Section(l.playlists) {
                    ForEach(library.playlists) { pl in
                        NavigationLink {
                            PlaylistDetailView(playlist: pl)
                        } label: {
                            HStack(spacing: 12) {
                                ArtworkView(urlString: pl.tracks.first?.artworkURL, size: 42, cornerRadius: 8)
                                VStack(alignment: .leading) {
                                    Text(pl.title).font(.subheadline.weight(.semibold)).foregroundStyle(colors.onSurface)
                                    Text("\(pl.tracks.count) tracks").font(.caption2).foregroundStyle(colors.onSurfaceMuted)
                                }
                            }
                        }
                    }
                    .onDelete { offsets in
                        for i in offsets { library.deletePlaylist(library.playlists[i].id) }
                    }
                }
                .listRowBackground(colors.surface.opacity(colors.isDark ? 0.52 : 0.72))
            }

            // Favorites
            Section("\(l.favorites) (\(library.favorites.count))") {
                if library.favorites.isEmpty {
                    Text(l.isFa ? "هنوز آهنگی لایک نکردی" : "No favorites yet").font(.caption).foregroundStyle(colors.onSurfaceMuted)
                } else {
                    ForEach(library.favorites) { t in
                        TrackRow(track: t, queueContext: library.favorites)
                    }
                }
            }
            .listRowBackground(colors.surface.opacity(colors.isDark ? 0.52 : 0.72))

            // Downloaded / Offline tracks
            Section("\(l.downloads) (\(library.downloadedTracks.count))") {
                if library.downloadedTracks.isEmpty {
                    Text(l.isFa ? "آهنگ‌های دانلودی یا ایمپورت‌شده اینجاست" : "Downloaded and imported files appear here").font(.caption).foregroundStyle(colors.onSurfaceMuted)
                } else {
                    ForEach(library.downloadedTracks) { t in
                        TrackRow(track: t, queueContext: library.downloadedTracks, showDownload: false)
                    }
                    .onDelete { offsets in
                        for i in offsets { library.deleteDownloaded(library.downloadedTracks[i]) }
                    }
                }
            }
            .listRowBackground(colors.surface.opacity(colors.isDark ? 0.52 : 0.72))
        }
        .scrollContentBackground(.hidden)
        .background(SonovaAmbientBackground())
        .navigationTitle(l.library)
        .navigationBarTitleDisplayMode(.inline)
        .safeAreaInset(edge: .bottom) { Color.clear.frame(height: 110) }
        .fileImporter(isPresented: $showImporter, allowedContentTypes: [.audio, .mp3, .mpeg4Audio], allowsMultipleSelection: true) { result in
            if case .success(let urls) = result {
                for u in urls {
                    if let imported = downloads.importLocalFile(from: u), let name = imported.localFileName {
                        library.registerOfflineTrack(imported, fileName: name, bitrateKbps: nil)
                    }
                }
            }
        }
        .alert(l.isFa ? "پلی‌لیست جدید" : "New Playlist", isPresented: $showCreatePlaylist) {
            TextField(l.isFa ? "نام پلی‌لیست" : "Playlist name", text: $newPlaylistName)
            Button(l.isFa ? "ساختن" : "Create") {
                library.createPlaylist(title: newPlaylistName)
                newPlaylistName = ""
            }
            Button(l.isFa ? "لغو" : "Cancel", role: .cancel) { newPlaylistName = "" }
        }
        .sheet(isPresented: $showDuplicates) {
            NavigationStack {
                let groups = library.findDuplicates()
                List {
                    if groups.isEmpty {
                        Text(l.isFa ? "هیچ آهنگ تکراری پیدا نشد 🎉" : "No duplicate tracks found").foregroundStyle(colors.onSurfaceMuted)
                    } else {
                        ForEach(groups.indices, id: \.self) { gi in
                            Section(groups[gi].first?.title ?? "Duplicate") {
                                ForEach(groups[gi]) { t in
                                    HStack {
                                        VStack(alignment: .leading) {
                                            Text(t.title).font(.subheadline.bold())
                                            Text("\(t.artist) · \(t.sourceLabel)").font(.caption).foregroundStyle(colors.onSurfaceMuted)
                                        }
                                        Spacer()
                                        Button(role: .destructive) { library.deleteDownloaded(t) } label: {
                                            Image(systemName: "trash")
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
                .navigationTitle(l.duplicates)
                .toolbar { Button("Done") { showDuplicates = false } }
            }
        }
        .sheet(isPresented: $showStats) {
            NavigationStack {
                List {
                    Section {
                        LabeledContent(l.isFa ? "کل پخش‌ها" : "Total Plays", value: "\(library.totalPlays)")
                        LabeledContent(l.downloads, value: "\(library.downloadedTracks.count)")
                        LabeledContent(l.favorites, value: "\(library.favorites.count)")
                    }
                    Section(l.isFa ? "بیشترین شنیده‌شده‌ها" : "Most Played") {
                        ForEach(library.mostPlayed) { t in
                            HStack {
                                VStack(alignment: .leading) {
                                    Text(t.title).font(.subheadline.weight(.semibold))
                                    Text(t.artist).font(.caption).foregroundStyle(colors.onSurfaceMuted)
                                }
                                Spacer()
                                Text("\(t.playCount)×").font(.caption.monospacedDigit()).foregroundStyle(colors.primary)
                            }
                        }
                    }
                }
                .navigationTitle(l.stats)
                .toolbar { Button("Done") { showStats = false } }
            }
        }
    }
}
