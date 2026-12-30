import SwiftUI

@main
struct SonovaApp: App {
    @State private var library = LibraryStore.shared
    @State private var player = PlayerEngine.shared
    @State private var downloads = DownloadManager.shared

    var body: some Scene {
        WindowGroup {
            SonovaRootView()
                .environment(library)
                .environment(player)
                .environment(downloads)
        }
    }
}

private struct SonovaRootView: View {
    @Environment(LibraryStore.self) private var library
    @Environment(\.colorScheme) private var systemScheme

    var body: some View {
        let colors = SonovaPaletteColors.resolve(
            palette: library.palette,
            mode: library.themeMode,
            systemScheme: systemScheme
        )
        MainTabView()
            .environment(\.sonovaColors, colors)
            .environment(\.locale, library.language.locale)
            .environment(\.layoutDirection, library.language.layoutDirection)
            .preferredColorScheme(colors.isDark ? .dark : .light)
            .tint(colors.primary)
    }
}
