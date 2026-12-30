import SwiftUI

struct MainTabView: View {
    @Environment(LibraryStore.self) private var library
    @Environment(PlayerEngine.self) private var player
    @Environment(\.sonovaColors) private var colors
    @State private var tab: TabRoute = .home

    var body: some View {
        let l = L10n(lang: library.language)
        Group {
            if #available(iOS 26.1, *) {
                TabView(selection: $tab) {
                    Tab(l.home, systemImage: "house.fill", value: TabRoute.home) {
                        NavigationStack { HomeView(selectedTab: $tab) }
                    }
                    Tab(l.radio, systemImage: "dot.radiowaves.left.and.right", value: TabRoute.radio) {
                        NavigationStack { RadioView() }
                    }
                    Tab(l.library, systemImage: "music.note.list", value: TabRoute.library) {
                        NavigationStack { LibraryView() }
                    }
                    Tab(l.settings, systemImage: "slider.horizontal.3", value: TabRoute.settings) {
                        NavigationStack { SettingsView() }
                    }
                    Tab(l.search, systemImage: "magnifyingglass", value: TabRoute.search, role: .search) {
                        NavigationStack { SearchView() }
                    }
                }
                .tabBarMinimizeBehavior(player.currentTrack == nil ? .never : .onScrollDown)
                .tabViewBottomAccessory(isEnabled: player.currentTrack != nil) {
                    GlassTabMiniPlayer()
                }
            } else {
                ZStack(alignment: .bottom) {
                    TabView(selection: $tab) {
                        NavigationStack { HomeView(selectedTab: $tab) }
                            .tabItem { Label(l.home, systemImage: "house.fill") }
                            .tag(TabRoute.home)

                        NavigationStack { SearchView() }
                            .tabItem { Label(l.search, systemImage: "magnifyingglass") }
                            .tag(TabRoute.search)

                        NavigationStack { RadioView() }
                            .tabItem { Label(l.radio, systemImage: "dot.radiowaves.left.and.right") }
                            .tag(TabRoute.radio)

                        NavigationStack { LibraryView() }
                            .tabItem { Label(l.library, systemImage: "music.note.list") }
                            .tag(TabRoute.library)

                        NavigationStack { SettingsView() }
                            .tabItem { Label(l.settings, systemImage: "slider.horizontal.3") }
                            .tag(TabRoute.settings)
                    }

                    if player.currentTrack != nil {
                        MiniPlayerBar()
                            .padding(.horizontal, 12)
                            .padding(.bottom, 58)
                            .transition(.move(edge: .bottom).combined(with: .opacity))
                    }
                }
            }
        }
        .sheet(isPresented: Bindable(player).showFullPlayer) {
            FullPlayerView()
                .environment(library)
                .environment(player)
                .environment(\.sonovaColors, colors)
                .environment(\.locale, library.language.locale)
                .environment(\.layoutDirection, library.language.layoutDirection)
                .preferredColorScheme(colors.isDark ? .dark : .light)
                .tint(colors.primary)
                .presentationDragIndicator(.visible)
        }
    }
}
