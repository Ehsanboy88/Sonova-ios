import SwiftUI

struct RadioView: View {
    @Environment(LibraryStore.self) private var library
    @Environment(PlayerEngine.self) private var player
    @Environment(\.sonovaColors) private var colors

    @State private var mode: Int = 0 // 0 = Live Radio, 1 = Genre Stations
    @State private var query = ""
    @State private var selectedTag = "All"
    @State private var stations: [SonovaTrack] = []
    @State private var isLoading = false

    private let tags = ["All", "Pop", "Rock", "Jazz", "Electronic", "Hip Hop", "Classical", "Lounge", "Persian", "News"]

    var body: some View {
        let l = L10n(lang: library.language)
        VStack(spacing: 10) {
            Picker("", selection: $mode) {
                Text(l.liveRadio).tag(0)
                Text(l.seedStations).tag(1)
            }
            .pickerStyle(.segmented)
            .padding(.horizontal)
            .padding(.top, 8)

            if mode == 0 {
                HStack(spacing: 10) {
                    Image(systemName: "magnifyingglass").foregroundStyle(colors.primary)
                    TextField(l.isFa ? "جستجوی ایستگاه یا کشور..." : "Search stations or country...", text: $query)
                        .submitLabel(.search)
                        .onSubmit { Task { await loadStations() } }
                }
                .padding(10)
                .background(colors.surfaceElevated)
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                .padding(.horizontal)

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(tags, id: \.self) { tag in
                            Button {
                                selectedTag = tag
                                Task { await loadStations() }
                            } label: {
                                Text(tag)
                                    .font(.caption.weight(.semibold))
                                    .padding(.horizontal, 14).padding(.vertical, 7)
                                    .background(selectedTag == tag ? colors.primary : colors.surface)
                                    .foregroundStyle(selectedTag == tag ? colors.background : colors.onSurface)
                                    .clipShape(Capsule())
                            }.buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal)
                }

                if isLoading {
                    Spacer(); ProgressView().tint(colors.primary); Spacer()
                } else {
                    ScrollView {
                        LazyVStack(spacing: 0) {
                            ForEach(stations) { st in
                                TrackRow(track: st, queueContext: stations, showDownload: false)
                                    .padding(.horizontal)
                            }
                        }
                        .padding(.bottom, 130)
                    }
                }
            } else {
                ScrollView {
                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 14) {
                        ForEach(["Pop", "Hip Hop", "Electronic", "Rock", "Persian", "Lo-Fi", "Jazz", "Workout"], id: \.self) { genre in
                            Button {
                                Task {
                                    let res = await MusicCatalogService.shared.searchAll(query: genre)
                                    if let first = res.tracks.first {
                                        player.playTrack(first, in: res.tracks.shuffled())
                                    }
                                }
                            } label: {
                                VStack(alignment: .leading, spacing: 8) {
                                    Image(systemName: "waveform.path.ecg")
                                        .font(.title2).foregroundStyle(colors.primary)
                                    Text("\(genre) Radio")
                                        .font(.headline).foregroundStyle(colors.onSurface)
                                    Text(l.isFa ? "صف پخش بی‌پایان" : "Non-stop mix")
                                        .font(.caption2).foregroundStyle(colors.onSurfaceMuted)
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(16)
                                .background(colors.surfaceElevated)
                                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding()
                    .padding(.bottom, 120)
                }
            }
        }
        .background(colors.background.ignoresSafeArea())
        .navigationTitle(l.radio)
        .navigationBarTitleDisplayMode(.inline)
        .task { if stations.isEmpty { await loadStations() } }
    }

    private func loadStations() async {
        isLoading = true
        stations = await RadioService.shared.fetchTopStations(tag: selectedTag, query: query)
        isLoading = false
    }
}
