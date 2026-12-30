import Foundation
import Observation

@MainActor
@Observable
final class DownloadManager: NSObject, URLSessionDownloadDelegate {
    static let shared = DownloadManager()

    nonisolated static var downloadsDirectory: URL {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
        let dir = docs.appendingPathComponent("SonovaDownloads", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    var jobs: [DownloadJob] = []
    private var activeTasks: [String: URLSessionDownloadTask] = [:]
    private var taskIdToTrackId: [Int: String] = [:]
    private var pendingTracks: [SonovaTrack] = []
    private var maxConcurrent = 2

    private var urlSession: URLSession!

    var onTrackDownloaded: ((SonovaTrack, String, Int?) -> Void)?

    override init() {
        super.init()
        let cfg = URLSessionConfiguration.default
        cfg.timeoutIntervalForRequest = 30
        cfg.timeoutIntervalForResource = 300
        self.urlSession = URLSession(configuration: cfg, delegate: self, delegateQueue: .main)
    }

    func enqueue(_ track: SonovaTrack, maxKbps: Int) {
        guard !track.isRadioStream else { return }
        if track.isOfflineAvailable { return }
        if jobs.contains(where: { $0.id == track.id && ($0.status == .queued || $0.status == .resolving || $0.status == .downloading) }) {
            return
        }
        jobs.removeAll { $0.id == track.id }
        jobs.insert(DownloadJob(id: track.id, track: track, status: .queued), at: 0)
        pendingTracks.append(track)
        pumpQueue(maxKbps: maxKbps)
    }

    func enqueueBatch(_ tracks: [SonovaTrack], maxKbps: Int) {
        for t in tracks { enqueue(t, maxKbps: maxKbps) }
    }

    func cancel(_ trackId: String) {
        if let task = activeTasks.removeValue(forKey: trackId) {
            task.cancel()
        }
        pendingTracks.removeAll { $0.id == trackId }
        if let idx = jobs.firstIndex(where: { $0.id == trackId }) {
            jobs[idx].status = .cancelled
        }
    }

    func clearFinished() {
        jobs.removeAll { $0.status == .completed || $0.status == .cancelled || $0.status == .failed }
    }

    func totalDiskBytes() -> Int64 {
        let fm = FileManager.default
        guard let items = try? fm.contentsOfDirectory(at: Self.downloadsDirectory, includingPropertiesForKeys: [.fileSizeKey]) else { return 0 }
        return items.reduce(0) { sum, url in
            let size = (try? url.resourceValues(forKeys: [.fileSizeKey]).fileSize) ?? 0
            return sum + Int64(size)
        }
    }

    func importLocalFile(from pickedURL: URL) -> SonovaTrack? {
        let secured = pickedURL.startAccessingSecurityScopedResource()
        defer { if secured { pickedURL.stopAccessingSecurityScopedResource() } }

        let ext = pickedURL.pathExtension.isEmpty ? "mp3" : pickedURL.pathExtension.lowercased()
        let base = pickedURL.deletingPathExtension().lastPathComponent
        let fileName = "local_\(UUID().uuidString.prefix(8)).\(ext)"
        let dest = Self.downloadsDirectory.appendingPathComponent(fileName)
        do {
            try FileManager.default.copyItem(at: pickedURL, to: dest)
            let parts = base.components(separatedBy: " - ")
            let artist = parts.count >= 2 ? parts[0].trimmingCharacters(in: .whitespaces) : "Imported File"
            let title = parts.count >= 2 ? parts.dropFirst().joined(separator: " - ").trimmingCharacters(in: .whitespaces) : base
            return SonovaTrack(
                id: "local_\(fileName)",
                title: title,
                artist: artist,
                durationSec: 0,
                localFileName: fileName,
                sourceLabel: "Local"
            )
        } catch {
            return nil
        }
    }

    private func pumpQueue(maxKbps: Int) {
        while activeTasks.count < maxConcurrent, !pendingTracks.isEmpty {
            let track = pendingTracks.removeFirst()
            guard let idx = jobs.firstIndex(where: { $0.id == track.id }) else { continue }
            jobs[idx].status = .resolving

            Task {
                let resolved = await StreamResolver.shared.resolve(for: track, maxKbps: maxKbps)
                guard let currentIdx = self.jobs.firstIndex(where: { $0.id == track.id }),
                      self.jobs[currentIdx].status == .resolving else { return }

                guard let resolved, !resolved.isPreview, !resolved.url.isFileURL else {
                    self.jobs[currentIdx].status = .failed
                    self.jobs[currentIdx].errorMessage = "No full non-DRM stream found"
                    self.pumpQueue(maxKbps: maxKbps)
                    return
                }

                var req = URLRequest(url: resolved.url)
                req.setValue("Mozilla/5.0 (iPhone; CPU iPhone OS 18_0 like Mac OS X)", forHTTPHeaderField: "User-Agent")
                let task = self.urlSession.downloadTask(with: req)
                self.activeTasks[track.id] = task
                self.taskIdToTrackId[task.taskIdentifier] = track.id
                self.jobs[currentIdx].status = .downloading
                self.jobs[currentIdx].track.bitrateKbps = resolved.bitrateKbps
                task.resume()
            }
        }
    }

    // MARK: - URLSessionDownloadDelegate

    nonisolated func urlSession(_ session: URLSession, downloadTask: URLSessionDownloadTask, didWriteData bytesWritten: Int64, totalBytesWritten: Int64, totalBytesExpectedToWrite: Int64) {
        let tid = downloadTask.taskIdentifier
        Task { @MainActor in
            guard let trackId = self.taskIdToTrackId[tid],
                  let idx = self.jobs.firstIndex(where: { $0.id == trackId }) else { return }
            self.jobs[idx].bytesReceived = totalBytesWritten
            self.jobs[idx].totalBytes = totalBytesExpectedToWrite
            if totalBytesExpectedToWrite > 0 {
                self.jobs[idx].progress = min(1.0, Double(totalBytesWritten) / Double(totalBytesExpectedToWrite))
            }
        }
    }

    nonisolated func urlSession(_ session: URLSession, downloadTask: URLSessionDownloadTask, didFinishDownloadingTo location: URL) {
        let tid = downloadTask.taskIdentifier
        let tmpCopy = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString + ".audio")
        try? FileManager.default.copyItem(at: location, to: tmpCopy)

        let ext = (downloadTask.response?.suggestedFilename as NSString?)?.pathExtension.lowercased()
        let finalExt = (ext?.isEmpty == false) ? ext! : "m4a"

        Task { @MainActor in
            defer {
                self.taskIdToTrackId.removeValue(forKey: tid)
                try? FileManager.default.removeItem(at: tmpCopy)
            }
            guard let trackId = self.taskIdToTrackId[tid],
                  let idx = self.jobs.firstIndex(where: { $0.id == trackId }) else { return }
            self.activeTasks.removeValue(forKey: trackId)

            let safeId = trackId.replacingOccurrences(of: "[^a-zA-Z0-9_]", with: "_", options: .regularExpression)
            let fileName = "\(safeId).\(finalExt)"
            let dest = Self.downloadsDirectory.appendingPathComponent(fileName)
            try? FileManager.default.removeItem(at: dest)
            do {
                try FileManager.default.moveItem(at: tmpCopy, to: dest)
                self.jobs[idx].status = .completed
                self.jobs[idx].progress = 1.0
                let doneTrack = self.jobs[idx].track
                self.onTrackDownloaded?(doneTrack, fileName, doneTrack.bitrateKbps)
            } catch {
                self.jobs[idx].status = .failed
                self.jobs[idx].errorMessage = error.localizedDescription
            }
            self.pumpQueue(maxKbps: LibraryStore.shared.qualityCap.rawValue)
        }
    }

    nonisolated func urlSession(_ session: URLSession, task: URLSessionTask, didCompleteWithError error: Error?) {
        guard let error else { return }
        let tid = task.taskIdentifier
        Task { @MainActor in
            guard let trackId = self.taskIdToTrackId.removeValue(forKey: tid),
                  let idx = self.jobs.firstIndex(where: { $0.id == trackId }) else { return }
            self.activeTasks.removeValue(forKey: trackId)
            if self.jobs[idx].status != .cancelled {
                self.jobs[idx].status = .failed
                self.jobs[idx].errorMessage = error.localizedDescription
            }
            self.pumpQueue(maxKbps: LibraryStore.shared.qualityCap.rawValue)
        }
    }
}
