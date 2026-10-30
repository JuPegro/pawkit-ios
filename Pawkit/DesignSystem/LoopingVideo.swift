import AVFoundation
import SwiftUI

/// Reproductores en loop, uno por video: varias vistas del mismo video (como las copias del
/// desenfoque progresivo) comparten el reproductor y se mantienen sincronizadas.
@MainActor
final class LoopingVideoCache {
    static let shared = LoopingVideoCache()

    private var players: [String: (player: AVQueuePlayer, looper: AVPlayerLooper)] = [:]

    /// Crea el reproductor por adelantado para que el video arranque al instante al mostrarse.
    func preload(_ resource: String) {
        _ = player(for: resource)
    }

    func player(for resource: String) -> AVQueuePlayer? {
        if let cached = players[resource] { return cached.player }
        guard let url = Bundle.main.url(forResource: resource, withExtension: "mp4") else { return nil }
        let player = AVQueuePlayer()
        player.isMuted = true
        player.preventsDisplaySleepDuringVideoPlayback = false
        // Es un archivo local: no hace falta esperar a llenar el búfer antes de empezar.
        player.automaticallyWaitsToMinimizeStalling = false
        let looper = AVPlayerLooper(player: player, templateItem: AVPlayerItem(url: url))
        players[resource] = (player, looper)
        return player
    }
}

/// Video en loop, sin sonido ni controles, que llena su espacio (como una imagen "fill").
/// Mientras carga muestra `<resource>-poster.jpg`, el primer cuadro del video.
struct LoopingVideoView: View {
    let resource: String
    var isPlaying = true
    /// `true` llena el espacio recortando; `false` muestra el video completo.
    var fills = true

    var body: some View {
        // La portada se dibuja sobre un Color.clear para que nunca imponga su propio tamaño
        // (un video horizontal en un marco alto, o vertical en uno ancho, desbordaría el marco).
        ZStack {
            Color.clear.overlay {
                if let poster = UIImage(named: "\(resource)-poster.jpg") {
                    Image(uiImage: poster)
                        .resizable()
                        .aspectRatio(contentMode: fills ? .fill : .fit)
                } else {
                    Color.black
                }
            }

            if let player = LoopingVideoCache.shared.player(for: resource) {
                PlayerLayerView(player: player, fills: fills)
                    .onAppear { update(player) }
                    .onChange(of: isPlaying) { update(player) }
            }
        }
        .clipped()
    }

    private func update(_ player: AVPlayer) {
        if isPlaying {
            player.play()
        } else {
            player.pause()
        }
    }
}

private struct PlayerLayerView: UIViewRepresentable {
    let player: AVPlayer
    var fills = true

    func makeUIView(context: Context) -> PlayerUIView {
        let view = PlayerUIView()
        view.playerLayer.player = player
        view.playerLayer.videoGravity = fills ? .resizeAspectFill : .resizeAspect
        return view
    }

    func updateUIView(_ view: PlayerUIView, context: Context) {
        view.playerLayer.player = player
        view.playerLayer.videoGravity = fills ? .resizeAspectFill : .resizeAspect
    }

    final class PlayerUIView: UIView {
        override static var layerClass: AnyClass { AVPlayerLayer.self }
        var playerLayer: AVPlayerLayer { layer as! AVPlayerLayer }
    }
}
