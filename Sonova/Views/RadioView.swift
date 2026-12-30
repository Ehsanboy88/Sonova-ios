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
        VStack(spacing: 12) {
            SonovaGlassSegmented(options: [l.liveRadio, l.seedStations], selection: $mode)
                .padding(.horizontal)
                .padding(.top, 8)

            if mode == 0 {
                HStack(spacing: 10) {
                    Image(systemName: "magnifyingglass").foregroundStyle(colors.primary)
                    TextField(l.isFa ? "جستجوی ایستگاه یا کشور..." : "Search stations or country...", text: $query)
                        .submitLabel(.search)
                        .onSubmit { Task { await loadStations() } }
                }
                .padding(12)
                .sonovaGlass(in: Capsule(), colors: colors, interactive: true)
                .padding(.horizontal)

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(tags, id: \.self) { tag in
                            let selected = (selectedTag == tag)
                            Button {
                                selectedTag = tag
                                Task { await loadStations() }
                            } label: {
                                Text(tag)
                                    .font(.caption.weight(.semibold))
                                    .padding(.horizontal, 14).padding(.vertical, 8)
                                    .background(selected ? colors.primary : colors.surfaceElevated.opacity(0.65))
                                    .foregroundStyle(selected ? colors.background : colors.onSurface)
                                    .overlay(Capsule().strokeBorder(Color.white.opacity(selected ? 0 : 0.14), lineWidth: 0.7))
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
                        LazyVStack(spacing: 2) {
                            ForEach(stations) { st in
                                TrackRow(track: st, queueContext: stations, showDownload: false)
                            }
                        }
                        .padding(8)
                        .sonovaFrostedPanel(colors: colors, cornerRadius: 24)
                        .padding(.horizontal)
                        .padding(.bottom, 140)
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
                                VStack(alignment: .leading, spacing: 10) {
                                    ZStack {
                                        Circle()
                                            .fill(colors.primary.opacity(0.18))
                                            .frame(width: 42, height: 42)
                                        Image(systemName: "waveform.path.ecg")
                                            .font(.title3.weight(.semibold))
                                            .foregroundStyle(colors.primary)
                                    }
                                    Text("\(genre) Radio")
                                        .font(.headline)
                                        .foregroundStyle(colors.onSurface)
                                    Text(l.isFa ? "صف پخش بی‌پایان" : "Non-stop mix")
                                        .font(.caption2)
                                        .foregroundStyle(colors.onSurfaceMuted)
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(16)
                                .sonovaGlass(in: RoundedRectangle(cornerRadius: 22, style: .continuous), colors: colors, interactive: true)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding()
                    .padding(.bottom, 130)
                }
            }
        }
        .background(SonovaAmbientBackground())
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
