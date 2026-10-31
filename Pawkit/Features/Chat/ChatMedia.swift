import AVFoundation
import Observation
import UIKit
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

/// Reproduce una nota de voz a la vez, con velocidad (1×, 1.5×, 2×) y progreso.
@MainActor
@Observable
final class VoicePlayer: NSObject, AVAudioPlayerDelegate {
    private(set) var playingURL: URL?
    private(set) var rate: Float = 1
    private var player: AVAudioPlayer?

    /// Avance de la nota que suena (0…1); 0 para las demás.
    func progress(of url: URL) -> Double {
        guard playingURL == url, let player, player.duration > 0 else { return 0 }
        return player.currentTime / player.duration
    }

    func elapsed(of url: URL) -> TimeInterval {
        playingURL == url ? player?.currentTime ?? 0 : 0
    }

    func cycleRate() {
        rate = rate == 1 ? 1.5 : (rate == 1.5 ? 2 : 1)
        player?.rate = rate
    }

    func toggle(_ url: URL) {
        if playingURL == url {
            player?.stop()
            playingURL = nil
            return
        }
        try? AVAudioSession.sharedInstance().setCategory(.playback)
        guard let player = try? AVAudioPlayer(contentsOf: url) else { return }
        player.delegate = self
        player.enableRate = true
        player.rate = rate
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

/// Archivos de ejemplo del hilo: una nota de voz sintetizada (WAV) y un informe PDF de varias
/// páginas, generados en el momento para no subir medios al repo.
enum ChatSamples {
    static func voiceNote(seconds: Double = 9) -> URL? {
        let url = URL.temporaryDirectory.appending(path: "pawkit-sample-voice.wav")
        if FileManager.default.fileExists(atPath: url.path) { return url }
        let rate = 22_050.0
        let count = Int(seconds * rate)
        var samples = [Int16](repeating: 0, count: count)
        for index in 0..<count {
            let t = Double(index) / rate
            // Sílabas: una nota que sube y baja con pausas, parecido al ritmo de una voz.
            let envelope = max(0, sin(t * .pi * 2.1)) * (0.6 + 0.4 * sin(t * 0.9))
            let pitch = 180 + 40 * sin(t * 3)
            samples[index] = Int16(envelope * 0.25 * sin(2 * .pi * pitch * t) * Double(Int16.max))
        }
        var data = Data()
        func append<T>(_ value: T) { withUnsafeBytes(of: value) { data.append(contentsOf: $0) } }
        let bytes = UInt32(count * 2)
        data.append(contentsOf: Array("RIFF".utf8)); append(UInt32(36 + bytes).littleEndian)
        data.append(contentsOf: Array("WAVEfmt ".utf8)); append(UInt32(16).littleEndian)
        append(UInt16(1).littleEndian); append(UInt16(1).littleEndian)
        append(UInt32(rate).littleEndian); append(UInt32(rate * 2).littleEndian)
        append(UInt16(2).littleEndian); append(UInt16(16).littleEndian)
        data.append(contentsOf: Array("data".utf8)); append(bytes.littleEndian)
        samples.forEach { append($0.littleEndian) }
        return (try? data.write(to: url)) != nil ? url : nil
    }

    /// Informe de laboratorio de 2 páginas.
    static func labReport(for pet: String) -> (url: URL, name: String, size: Int64)? {
        let name = String(localized: "Blood test – \(pet).pdf")
        let url = URL.temporaryDirectory.appending(path: name)
        let page = CGRect(x: 0, y: 0, width: 612, height: 792)
        let renderer = UIGraphicsPDFRenderer(bounds: page)
        try? renderer.writePDF(to: url) { context in
            let green = UIColor(red: 0.09, green: 0.62, blue: 0.36, alpha: 1)
            let rows = [("Hemoglobin", "14.2 g/dL", "12–18"), ("White cells", "9.8 ×10³/µL", "6–17"),
                        ("Platelets", "310 ×10³/µL", "200–500"), ("Glucose", "96 mg/dL", "70–143"),
                        ("Creatinine", "1.1 mg/dL", "0.5–1.8"), ("ALT", "42 U/L", "10–125")]
            for number in 1...2 {
                context.beginPage()
                green.setFill(); UIRectFill(CGRect(x: 0, y: 0, width: 612, height: 90))
                ("Pawkit Veterinary Lab" as NSString).draw(at: CGPoint(x: 48, y: 32),
                    withAttributes: [.font: UIFont.boldSystemFont(ofSize: 22), .foregroundColor: UIColor.white])
                (String(localized: "Blood test results – \(pet)") as NSString).draw(at: CGPoint(x: 48, y: 120),
                    withAttributes: [.font: UIFont.boldSystemFont(ofSize: 18)])
                for (index, row) in rows.enumerated() {
                    let y = 170 + CGFloat(index) * 34
                    (row.0 as NSString).draw(at: CGPoint(x: 48, y: y), withAttributes: [.font: UIFont.systemFont(ofSize: 14)])
                    (row.1 as NSString).draw(at: CGPoint(x: 280, y: y), withAttributes: [.font: UIFont.boldSystemFont(ofSize: 14)])
                    (row.2 as NSString).draw(at: CGPoint(x: 450, y: y),
                        withAttributes: [.font: UIFont.systemFont(ofSize: 13), .foregroundColor: UIColor.gray])
                }
                ("Page \(number) of 2" as NSString).draw(at: CGPoint(x: 48, y: 740),
                    withAttributes: [.font: UIFont.systemFont(ofSize: 11), .foregroundColor: UIColor.gray])
            }
        }
        let size = (try? FileManager.default.attributesOfItem(atPath: url.path)[.size] as? Int64) ?? 0
        return size > 0 ? (url, name, size) : nil
    }

    /// Copia un video de muestra del paquete para usarlo como video del veterinario.
    static func video(named resource: String) async -> PetMedia? {
        guard let source = Bundle.main.url(forResource: resource, withExtension: "mp4") else { return nil }
        let copy = URL.temporaryDirectory.appending(path: "\(UUID().uuidString).mp4")
        guard (try? FileManager.default.copyItem(at: source, to: copy)) != nil else { return nil }
        return await PetMedia.video(from: copy)
    }
}
