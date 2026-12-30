# Sonova iOS (SwiftUI)

Native iOS 17+ SwiftUI edition inspired by [Sonova](https://github.com/sudoRmMyLife/sonova) / [Unstream](https://github.com/amiralibg/unstream).

- **No account or API keys required**
- **Unified Search & Link Paste:** Deezer, Apple Music & Audius + Spotify / Deezer / Apple Music / YouTube / SoundCloud URLs
- **Full Player:** Queue (reorder/swipe), shuffle, repeat, sleep timer with fade-out, playback speed, real 6-band EQ (`AVAudioEngine` on local/offline files), synced tap-to-seek lyrics (`LRCLIB`), Lock Screen controls
- **Live Radio & Seed Stations:** Thousands of live stations via Radio Browser with ICY now-playing metadata + artist seed queues
- **Offline Library:** Non-DRM full-track racing (`JioSaavn` up to 320 kbps m4a → `Audius` → `Piped`) with catalog 30s preview fallback, Files importer, user playlists, duplicate finder, listening stats, M3U export
- **6 Themes + EN / فارسی RTL** instant switch (`Midnight Gold`, `Royal Purple`, `Ocean Sapphire`, `Rose Quartz`, `Emerald`, `Light Ivory`)

### iOS Platform Note
Python `yt-dlp`, runtime binary updates, bundled `FFmpeg` subprocesses, and whole-device music scanning are omitted due to iOS sandbox restrictions.
