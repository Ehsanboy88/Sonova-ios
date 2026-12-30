import AVFoundation
import Foundation
import MediaPlayer
import Observation

@MainActor
@Observable
final class PlayerEngine: NSObject {
    static let shared = PlayerEngine()

    var queue: [SonovaTrack] = []
    var currentIndex: Int = 0
    var currentTrack: SonovaTrack?
    var isPlaying: Bool = false
    var isResolving: Bool = false
    var currentTime: Double = 0
    var duration: Double = 0
    var playbackRate: Float = 1.0
    var isShuffle: Bool = false
    var repeatMode: RepeatMode = .off
    var activeSourceBadge: String = ""
    var isPreviewPlaying: Bool = false
    var liveRadioTitle: String = ""
    var errorBanner: String?

    var lyrics: [LyricLine] = []
    var sleepTimerRemaining: Int = 0 // seconds, 0 = off

    var showFullPlayer: Bool = false

    private var player = AVPlayer()
    private var timeObserver: Any?
    private var statusObserver: NSKeyValueObservation?
    private var endObserver: NSObjectProtocol?
    private var metadataOutput: AVPlayerItemMetadataOutput?
    private var sleepTask: Task<Void, Never>?
    private var loadTask: Task<Void, Never>?

    // Real 6-band EQ via AVAudioEngine for local/offline files
    private var audioEngine = AVAudioEngine()
    private var enginePlayer = AVAudioPlayerNode()
    private var eqNode = AVAudioUnitEQ(numberOfBands: 6)
    private var timePitchNode = AVAudioUnitTimePitch()
    private var usingEngine: Bool = false
    private var engineFileLength: Double = 0
    private var engineSeekOffset: Double = 0
    private var engineTimer: Task<Void, Never>?
    private var engineFile: AVAudioFile?

    private let eqFrequencies: [Float] = [60, 230, 910, 3600, 7500, 14000]

    override init() {
        super.init()
        configureAudioSession()
        setupEQBands()
        setupRemoteCommands()
        applyEQ(LibraryStore.shared.eqPreset)
    }

    private func configureAudioSession() {
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.playback, mode: .default, options: [])
        try? session.setActive(true)
    }

    private func setupEQBands() {
        for (i, freq) in eqFrequencies.enumerated() {
            let band = eqNode.bands[i]
            band.filterType = .parametric
            band.frequency = freq
            band.bandwidth = 1.0
            band.bypass = false
            band.gain = 0
        }
        audioEngine.attach(enginePlayer)
        audioEngine.attach(timePitchNode)
        audioEngine.attach(eqNode)
        audioEngine.connect(enginePlayer, to: timePitchNode, format: nil)
        audioEngine.connect(timePitchNode, to: eqNode, format: nil)
        audioEngine.connect(eqNode, to: audioEngine.mainMixerNode, format: nil)
    }

    func applyEQ(_ preset: EQPreset) {
        for (i, gain) in preset.gains.enumerated() where i < eqNode.bands.count {
            eqNode.bands[i].gain = gain
        }
        LibraryStore.shared.eqPreset = preset
    }

    func setRate(_ rate: Float) {
        playbackRate = rate
        timePitchNode.rate = rate
        if !usingEngine && isPlaying {
            player.rate = rate
        }
    }

    // MARK: - Playback Controls

    func playTrack(_ track: SonovaTrack, in list: [SonovaTrack]? = nil) {
        if let list, !list.isEmpty {
            queue = list
            currentIndex = list.firstIndex(where: { $0.id == track.id }) ?? 0
        } else if let idx = queue.firstIndex(where: { $0.id == track.id }) {
            currentIndex = idx
        } else {
            queue = [track]
            currentIndex = 0
        }
        loadCurrent()
    }

    func addToQueue(_ track: SonovaTrack) {
        if queue.isEmpty {
            playTrack(track)
        } else {
            queue.append(track)
        }
    }

    func moveQueue(from source: IndexSet, to destination: Int) {
        let currentId = currentTrack?.id
        queue.move(fromOffsets: source, toOffset: destination)
        if let cid = currentId, let idx = queue.firstIndex(where: { $0.id == cid }) {
            currentIndex = idx
        }
    }

    func removeFromQueue(at index: Int) {
        guard queue.indices.contains(index) else { return }
        let wasCurrent = (index == currentIndex)
        queue.remove(at: index)
        if queue.isEmpty {
            stop()
            return
        }
        if index < currentIndex { currentIndex -= 1 }
        if currentIndex >= queue.count { currentIndex = queue.count - 1 }
        if wasCurrent { loadCurrent() }
    }

    func togglePlayPause() {
        guard currentTrack != nil else { return }
        if isPlaying {
            pause()
        } else {
            resume()
        }
    }

    func pause() {
        if usingEngine {
            enginePlayer.pause()
        } else {
            player.pause()
        }
        isPlaying = false
        updateNowPlaying()
    }

    func resume() {
        try? AVAudioSession.sharedInstance().setActive(true)
        if usingEngine {
            if !audioEngine.isRunning { try? audioEngine.start() }
            enginePlayer.play()
        } else {
            player.playImmediately(atRate: playbackRate)
        }
        isPlaying = true
        updateNowPlaying()
    }

    func next() {
        guard !queue.isEmpty else { return }
        if isShuffle && queue.count > 1 {
            var nextIdx = Int.random(in: 0..<queue.count)
            if nextIdx == currentIndex { nextIdx = (nextIdx + 1) % queue.count }
            currentIndex = nextIdx
        } else if currentIndex + 1 < queue.count {
            currentIndex += 1
        } else if repeatMode == .all {
            currentIndex = 0
        } else {
            pause()
            return
        }
        loadCurrent()
    }

    func previous() {
        if currentTime > 4 {
            seek(to: 0)
            return
        }
        guard !queue.isEmpty else { return }
        currentIndex = (currentIndex - 1 + queue.count) % queue.count
        loadCurrent()
    }

    func seek(to seconds: Double) {
        guard let track = currentTrack, !track.isRadioStream else { return }
        let clamped = max(0, min(seconds, max(duration, 1)))
        if usingEngine, let file = engineFile {
            let sr = file.processingFormat.sampleRate
            let startFrame = AVAudioFramePosition(clamped * sr)
            let remaining = max(0, file.length - startFrame)
            let wasPlaying = isPlaying
            enginePlayer.stop()
            engineSeekOffset = clamped
            currentTime = clamped
            if remaining > 0 {
                enginePlayer.scheduleSegment(file, startingFrame: startFrame, frameCount: AVAudioFrameCount(remaining), at: nil) { [weak self] in
                    Task { @MainActor in
                        guard let self, self.isPlaying, self.currentTime >= self.duration - 1.2 else { return }
                        self.handleTrackEnd()
                    }
                }
                if wasPlaying { enginePlayer.play() }
            }
        } else {
            player.seek(to: CMTime(seconds: clamped, preferredTimescale: 600))
            currentTime = clamped
        }
        updateNowPlaying()
    }

    func stop() {
        loadTask?.cancel()
        cleanupObservers()
        engineTimer?.cancel()
        enginePlayer.stop()
        player.replaceCurrentItem(with: nil)
        usingEngine = false
        currentTrack = nil
        isPlaying = false
        currentTime = 0
        duration = 0
        lyrics = []
        MPNowPlayingInfoCenter.default().nowPlayingInfo = nil
    }

    // MARK: - Sleep Timer with Fade-Out

    func setSleepTimer(minutes: Int) {
        sleepTask?.cancel()
        player.volume = 1.0
        audioEngine.mainMixerNode.outputVolume = 1.0
        guard minutes > 0 else {
            sleepTimerRemaining = 0
            return
        }
        sleepTimerRemaining = minutes * 60
        sleepTask = Task {
            while sleepTimerRemaining > 0 && !Task.isCancelled {
                try? await Task.sleep(for: .seconds(1))
                sleepTimerRemaining -= 1
                if sleepTimerRemaining <= 10 && sleepTimerRemaining > 0 {
                    let vol = Float(sleepTimerRemaining) / 10.0
                    player.volume = vol
                    audioEngine.mainMixerNode.outputVolume = vol
                }
            }
            if !Task.isCancelled {
                pause()
                player.volume = 1.0
                audioEngine.mainMixerNode.outputVolume = 1.0
                sleepTimerRemaining = 0
            }
        }
    }

    // MARK: - Internal Loader

    private func loadCurrent() {
        guard queue.indices.contains(currentIndex) else { return }
        let raw = queue[currentIndex]
        let track = LibraryStore.shared.offlineCopy(of: raw)

        loadTask?.cancel()
        cleanupObservers()
        engineTimer?.cancel()
        enginePlayer.stop()
        player.replaceCurrentItem(with: nil)
        usingEngine = false

        currentTrack = track
        isResolving = true
        isPlaying = false
        currentTime = 0
        duration = Double(track.durationSec)
        liveRadioTitle = ""
        errorBanner = nil
        lyrics = []
        activeSourceBadge = track.isRadioStream ? "Live Radio" : ""
        isPreviewPlaying = false

        LibraryStore.shared.recordPlay(track)

        // Fetch lyrics asynchronously
        if !track.isRadioStream {
            Task {
                let fetched = await LyricsService.shared.fetchLyrics(for: track)
                if self.currentTrack?.id == track.id {
                    self.lyrics = fetched
                }
            }
        }

        // Offline mode check
        if LibraryStore.shared.offlineMode && !track.isOfflineAvailable {
            isResolving = false
            errorBanner = LibraryStore.shared.language == .fa ? "حالت آفلاین روشن است" : "Offline mode is enabled"
            return
        }

        loadTask = Task {
            let resolved = await StreamResolver.shared.resolve(for: track, maxKbps: LibraryStore.shared.qualityCap.rawValue)
            if Task.isCancelled { return }
            self.isResolving = false

            guard let resolved else {
                self.errorBanner = LibraryStore.shared.language == .fa ? "استریم قابل پخش پیدا نشد" : "No playable stream found"
                return
            }

            self.isPreviewPlaying = resolved.isPreview
            if let kbps = resolved.bitrateKbps {
                self.activeSourceBadge = "\(resolved.source) · \(kbps) kbps"
            } else {
                self.activeSourceBadge = resolved.source
            }

            if resolved.url.isFileURL, self.startLocalEngine(url: resolved.url) {
                return
            }
            self.startAVPlayer(url: resolved.url, isRadio: track.isRadioStream)
        }
    }

    private func startLocalEngine(url: URL) -> Bool {
        do {
            let file = try AVAudioFile(forReading: url)
            engineFile = file
            engineFileLength = Double(file.length) / file.processingFormat.sampleRate
            duration = engineFileLength
            engineSeekOffset = 0
            currentTime = 0

            audioEngine.stop()
            audioEngine.reset()
            audioEngine.disconnectNodeOutput(enginePlayer)
            audioEngine.disconnectNodeOutput(timePitchNode)
            audioEngine.disconnectNodeOutput(eqNode)
            audioEngine.connect(enginePlayer, to: timePitchNode, format: file.processingFormat)
            audioEngine.connect(timePitchNode, to: eqNode, format: file.processingFormat)
            audioEngine.connect(eqNode, to: audioEngine.mainMixerNode, format: file.processingFormat)
            timePitchNode.rate = playbackRate
            applyEQ(LibraryStore.shared.eqPreset)

            try audioEngine.start()
            enginePlayer.scheduleFile(file, at: nil) { [weak self] in
                Task { @MainActor in
                    guard let self, self.isPlaying, self.currentTime >= self.duration - 1.2 else { return }
                    self.handleTrackEnd()
                }
            }
            enginePlayer.play()
            usingEngine = true
            isPlaying = true
            updateNowPlaying()

            engineTimer = Task {
                while !Task.isCancelled {
                    try? await Task.sleep(for: .milliseconds(400))
                    guard self.usingEngine, self.isPlaying,
                          let nodeTime = self.enginePlayer.lastRenderTime,
                          let playerTime = self.enginePlayer.playerTime(forNodeTime: nodeTime) else { continue }
                    let secs = self.engineSeekOffset + Double(playerTime.sampleTime) / playerTime.sampleRate
                    self.currentTime = max(0, min(secs, self.duration))
                    self.updateNowPlaying()
                }
            }
            return true
        } catch {
            return false
        }
    }

    private func startAVPlayer(url: URL, isRadio: Bool) {
        let item = AVPlayerItem(url: url)
        if isRadio {
            let out = AVPlayerItemMetadataOutput(identifiers: nil)
            out.setDelegate(self, queue: .main)
            item.add(out)
            metadataOutput = out
        }

        player.replaceCurrentItem(with: item)
        player.playImmediately(atRate: playbackRate)
        isPlaying = true
        updateNowPlaying()

        let interval = CMTime(seconds: 0.4, preferredTimescale: 600)
        timeObserver = player.addPeriodicTimeObserver(forInterval: interval, queue: .main) { [weak self] t in
            Task { @MainActor in
                guard let self, !self.usingEngine else { return }
                let s = t.seconds
                if s.isFinite { self.currentTime = s }
                if let d = self.player.currentItem?.duration.seconds, d.isFinite && d > 0 {
                    self.duration = d
                }
                self.updateNowPlaying()
            }
        }

        statusObserver = item.observe(\.status, options: [.new]) { [weak self] observed, _ in
            Task { @MainActor in
                if observed.status == .failed {
                    self?.errorBanner = observed.error?.localizedDescription ?? "Stream failed"
                    self?.isPlaying = false
                }
            }
        }

        endObserver = NotificationCenter.default.addObserver(forName: .AVPlayerItemDidPlayToEndTime, object: item, queue: .main) { [weak self] _ in
            Task { @MainActor in self?.handleTrackEnd() }
        }
    }

    private func handleTrackEnd() {
        if repeatMode == .one {
            seek(to: 0)
            resume()
        } else {
            next()
        }
    }

    private func cleanupObservers() {
        if let obs = timeObserver {
            player.removeTimeObserver(obs)
            timeObserver = nil
        }
        statusObserver?.invalidate()
        statusObserver = nil
        if let end = endObserver {
            NotificationCenter.default.removeObserver(end)
            endObserver = nil
        }
        metadataOutput = nil
    }

    private func setupRemoteCommands() {
        let rc = MPRemoteCommandCenter.shared()
        rc.playCommand.addTarget { [weak self] _ in Task { @MainActor in self?.resume() }; return .success }
        rc.pauseCommand.addTarget { [weak self] _ in Task { @MainActor in self?.pause() }; return .success }
        rc.nextTrackCommand.addTarget { [weak self] _ in Task { @MainActor in self?.next() }; return .success }
        rc.previousTrackCommand.addTarget { [weak self] _ in Task { @MainActor in self?.previous() }; return .success }
        rc.changePlaybackPositionCommand.addTarget { [weak self] event in
            guard let e = event as? MPChangePlaybackPositionCommandEvent else { return .commandFailed }
            Task { @MainActor in self?.seek(to: e.positionTime) }
            return .success
        }
    }

    private func updateNowPlaying() {
        guard let track = currentTrack else { return }
        var info: [String: Any] = [
            MPMediaItemPropertyTitle: liveRadioTitle.isEmpty ? track.title : liveRadioTitle,
            MPMediaItemPropertyArtist: liveRadioTitle.isEmpty ? track.artist : track.title,
            MPNowPlayingInfoPropertyElapsedPlaybackTime: currentTime,
            MPNowPlayingInfoPropertyPlaybackRate: isPlaying ? Double(playbackRate) : 0.0
        ]
        if duration > 0 && !track.isRadioStream {
            info[MPMediaItemPropertyPlaybackDuration] = duration
        }
        MPNowPlayingInfoCenter.default().nowPlayingInfo = info
    }
}

extension PlayerEngine: AVPlayerItemMetadataOutputPushDelegate {
    nonisolated func metadataOutput(_ output: AVPlayerItemMetadataOutput, didOutputTimedMetadataGroups groups: [AVTimedMetadataGroup], from track: AVPlayerItemTrack?) {
        for group in groups {
            for item in group.items {
                Task { @MainActor in
                    if let title = try? await item.load(.stringValue), !title.trimmingCharacters(in: .whitespaces).isEmpty {
                        self.liveRadioTitle = title.trimmingCharacters(in: .whitespaces)
                        self.updateNowPlaying()
                    }
                }
            }
        }
    }
}
