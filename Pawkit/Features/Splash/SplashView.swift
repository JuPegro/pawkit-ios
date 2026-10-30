import SwiftUI

/// Splash: sobre el fondo de marca, el logo entra con rebote, la huellita de la "i" saluda y
/// todo se desvanece hacia la app (o el login, que tiene el mismo fondo).
struct SplashView: View {
    var onFinish: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var logoShown = false
    @State private var logoPopped = false
    @State private var dotRotation = 0.0
    @State private var taglineShown = false
    @State private var fadedOut = false

    private static let outline = AnyShapeStyle(LinearGradient(colors: [Theme.green, Theme.greenDark],
                                                             startPoint: .top, endPoint: .bottom))

    var body: some View {
        ZStack {
            PawkitGradientBackground()

            VStack(spacing: 14) {
                PawkitLogo(size: 64, dotColor: .white, showsMark: false, outline: Self.outline)
                    .rotationEffect(.degrees(dotRotation), anchor: .bottom)
                    .scaleEffect(logoShown ? (logoPopped ? 1.06 : 1) : 0.6)
                    .opacity(logoShown ? 1 : 0)
                Text("Every pet deserves a home")
                    .font(.headline)
                    .foregroundStyle(Theme.greenDark.opacity(0.8))
                    .opacity(taglineShown ? 1 : 0)
                    .offset(y: taglineShown ? 0 : 8)
            }
        }
        .scaleEffect(fadedOut ? 1.08 : 1)
        .opacity(fadedOut ? 0 : 1)
        .allowsHitTesting(!fadedOut)
        .accessibilityElement()
        .accessibilityLabel(Text(verbatim: "Pawkit"))
        .task { await run() }
    }

    private func run() async {
        let start = ContinuousClock.now
        func at(_ seconds: Double) async {
            try? await Task.sleep(until: start + .milliseconds(Int(seconds * 1000)), clock: .continuous)
        }

        if reduceMotion {
            withAnimation(.easeOut(duration: 0.3)) { logoShown = true; taglineShown = true }
            await at(1.0)
            withAnimation(.easeOut(duration: 0.3)) { fadedOut = true }
            await at(1.3)
            onFinish()
            return
        }

        await at(0.15)
        withAnimation(.spring(duration: 0.5, bounce: 0.45)) { logoShown = true }
        await at(0.55)
        withAnimation(.spring(duration: 0.25, bounce: 0.5)) { logoPopped = true }
        await at(0.8)
        withAnimation(.spring(duration: 0.3, bounce: 0.3)) { logoPopped = false }
        withAnimation(.easeOut(duration: 0.4)) { taglineShown = true }

        // Pequeño saludo del logo.
        await at(1.05)
        withAnimation(.easeInOut(duration: 0.15)) { dotRotation = -4 }
        await at(1.2)
        withAnimation(.easeInOut(duration: 0.15)) { dotRotation = 4 }
        await at(1.35)
        withAnimation(.spring(duration: 0.3, bounce: 0.5)) { dotRotation = 0 }

        await at(1.9)
        withAnimation(.easeIn(duration: 0.4)) { fadedOut = true }
        await at(2.3)
        onFinish()
    }
}

#Preview {
    SplashView {}
}
