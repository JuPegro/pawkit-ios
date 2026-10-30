import AVFoundation

/// Campanita suave generada en el momento (dos notas que se apagan solas), sin archivos de
/// sonido. Usa la sesión `.ambient`: respeta el modo silencio y no corta la música.
@MainActor
final class SoftChime {
    static let shared = SoftChime()

    private let engine = AVAudioEngine()
    private let player = AVAudioPlayerNode()
    private let format = AVAudioFormat(standardFormatWithSampleRate: 44_100, channels: 1)!

    private init() {
        engine.attach(player)
        engine.connect(player, to: engine.mainMixerNode, format: format)
        engine.mainMixerNode.outputVolume = 0.35
    }

    enum Tone {
        /// Al aparecer algo nuevo: dos notas que suben.
        case appear
        /// Al confirmar: un acorde corto y brillante.
        case success

        var notes: [(frequency: Double, delay: Double)] {
            switch self {
            case .appear: [(659.25, 0), (987.77, 0.12)]          // Mi5 → Si5
            case .success: [(783.99, 0), (1046.5, 0.06), (1318.5, 0.12)] // Sol5, Do6, Mi6
            }
        }
    }

    func play(_ tone: Tone) {
        do {
            try AVAudioSession.sharedInstance().setCategory(.ambient, options: .mixWithOthers)
            if !engine.isRunning { try engine.start() }
        } catch {
            return
        }
        player.scheduleBuffer(buffer(for: tone))
        player.play()
    }

    /// Mezcla las notas con un ataque corto y una caída exponencial.
    private func buffer(for tone: Tone) -> AVAudioPCMBuffer {
        let sampleRate = format.sampleRate
        let duration = 0.9
        let frames = AVAudioFrameCount(sampleRate * duration)
        let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frames)!
        buffer.frameLength = frames
        let samples = buffer.floatChannelData![0]

        for frame in 0..<Int(frames) {
            let time = Double(frame) / sampleRate
            var value = 0.0
            for note in tone.notes where time >= note.delay {
                let t = time - note.delay
                let attack = min(1, t / 0.012)
                let decay = exp(-t * 5.5)
                // Un poco de la octava de arriba le da timbre de campanita.
                value += (sin(2 * .pi * note.frequency * t) + 0.25 * sin(4 * .pi * note.frequency * t))
                    * attack * decay
            }
            samples[frame] = Float(value / Double(tone.notes.count) * 0.6)
        }
        return buffer
    }
}
