import AVFoundation
import Observation
import UniformTypeIdentifiers

/// Graba notas de voz para el chat (pide permiso de micrófono la primera vez).
@MainActor
@Observable
final class VoiceRecorder {
    private(set) var isRecording = false
    private(set) var startedAt: Date?
    private var recorder: AVAudioRecorder?

    /// Empieza a grabar; devuelve `false` si no hay permiso.
    func start() async -> Bool {
        guard await AVAudioApplication.requestRecordPermission() else { return false }
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.playAndRecord, mode: .default, options: [.defaultToSpeaker])
        try? session.setActive(true)
        let url = URL.temporaryDirectory.appending(path: "\(UUID().uuidString).m4a")
        let settings: [String: Any] = [AVFormatIDKey: kAudioFormatMPEG4AAC, AVSampleRateKey: 44_100,
                                       AVNumberOfChannelsKey: 1]
        guard let recorder = try? AVAudioRecorder(url: url, settings: settings), recorder.record() else {
            return false
        }
        self.recorder = recorder
        isRecording = true
        startedAt = .now
        return true
    }

    /// Termina y devuelve el archivo con su duración (nil si fue demasiado corta).
    func stop() -> (url: URL, duration: TimeInterval)? {
        guard let recorder else { return nil }
        let duration = recorder.currentTime
        recorder.stop()
        self.recorder = nil
        isRecording = false
        startedAt = nil
        return duration >= 0.5 ? (recorder.url, duration) : nil
    }

    func cancel() {
        recorder?.stop()
        recorder?.deleteRecording()
        recorder = nil
        isRecording = false
        startedAt = nil
    }
}

/// Reproduce una nota de voz a la vez.
@MainActor
@Observable
final class VoicePlayer: NSObject, AVAudioPlayerDelegate {
    private(set) var playingURL: URL?
    private var player: AVAudioPlayer?

    func toggle(_ url: URL) {
        if playingURL == url {
            player?.stop()
            playingURL = nil
            return
        }
        try? AVAudioSession.sharedInstance().setCategory(.playback)
        guard let player = try? AVAudioPlayer(contentsOf: url) else { return }
        player.delegate = self
        player.play()
        self.player = player
        playingURL = url
    }

    nonisolated func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        Task { @MainActor in self.playingURL = nil }
    }
}

/// Copia un documento elegido con `fileImporter` a un archivo propio de la app.
enum ChatFiles {
    static let documentTypes: [UTType] = [.pdf, .image, .plainText, .rtf, .spreadsheet, .presentation, .data]

    static func importDocument(_ url: URL) -> (url: URL, name: String, size: Int64)? {
        let access = url.startAccessingSecurityScopedResource()
        defer { if access { url.stopAccessingSecurityScopedResource() } }
        let copy = URL.temporaryDirectory.appending(path: "\(UUID().uuidString)-\(url.lastPathComponent)")
        guard (try? FileManager.default.copyItem(at: url, to: copy)) != nil else { return nil }
        let size = (try? FileManager.default.attributesOfItem(atPath: copy.path)[.size] as? Int64) ?? 0
        return (copy, url.lastPathComponent, size)
    }
}
