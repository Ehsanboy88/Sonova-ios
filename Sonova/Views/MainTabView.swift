import SwiftUI

struct MainTabView: View {
    @Environment(LibraryStore.self) private var library
    @Environment(PlayerEngine.self) private var player
    @Environment(\.sonovaColors) private var colors
    @State private var tab: TabRoute = .home

    var body: some View {
        let l = L10n(lang: library.language)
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
        .sheet(isPresented: Bindable(player).showFullPlayer) {
            FullPlayerView()
                .environment(library)
                .environment(player)
                .environment(\.sonovaColors, colors)
                .environment(\.locale, library.language.locale)
                .environment(\.layoutDirection, library.language.layoutDirection)
                .preferredColorScheme(colors.isDark ? .dark : .light)
                .tint(colors.primary)
        }
    }
}
