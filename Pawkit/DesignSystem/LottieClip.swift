import Lottie
import SwiftUI

/// Animación Lottie de `Resources/Animations` que se reproduce una vez al aparecer y se queda en
/// `endFrame` (algunas, como "success", quedan vacías en los últimos cuadros).
struct LottieClip: View {
    let name: String
    var size: CGFloat = 160
    var endFrame: AnimationFrameTime?

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let animation = LottieAnimation.named(name, bundle: .main)
        let end = endFrame ?? animation?.endFrame ?? 0
        LottieView(animation: animation)
            .playbackMode(reduceMotion
                          ? .paused(at: .frame(end))
                          : .playing(.fromFrame(0, toFrame: end, loopMode: .playOnce)))
            .resizable()
            .frame(width: size, height: size)
            .accessibilityHidden(true)
    }
}
