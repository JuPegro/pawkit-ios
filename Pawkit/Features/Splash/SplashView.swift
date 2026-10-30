import SwiftUI

/// Splash: sobre el fondo de marca, "Pawkit" aparece letra por letra (blanco con borde verde),
/// la huellita de la "i" se balancea y todo se desvanece hacia la app o el login.
struct SplashView: View {
    var onFinish: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private static let letters = ["P", "a", "w", "k", "ı", "t"]
    private static let dotlessIIndex = 4
    private static let size: CGFloat = 64
    private static let outline = LinearGradient(colors: [Theme.green, Theme.greenDark],
                                                startPoint: .top, endPoint: .bottom)

    @State private var visibleLetters = 0
    @State private var dotRotation = 0.0
    @State private var taglineShown = false
    @State private var fadedOut = false

    var body: some View {
        ZStack {
            PawkitGradientBackground()

            VStack(spacing: 14) {
                HStack(spacing: 0) {
                    ForEach(Self.letters.indices, id: \.self) { index in
                        letter(index)
                            .scaleEffect(index < visibleLetters ? 1 : 0.01, anchor: .bottom)
                            .opacity(index < visibleLetters ? 1 : 0)
                    }
                }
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

    /// Una letra blanca con borde verde grueso (copias desplazadas en círculo por detrás).
    private func letter(_ index: Int) -> some View {
        let glyph = Text(verbatim: Self.letters[index])
            .font(.system(size: Self.size, weight: .heavy, design: .rounded))
        return ZStack {
            ForEach(0..<16, id: \.self) { step in
                let angle = Double(step) / 16 * 2 * .pi
                glyph.foregroundStyle(Self.outline)
                    .offset(x: cos(angle) * Self.size * 0.09, y: sin(angle) * Self.size * 0.09)
            }
            glyph.foregroundStyle(.white)
        }
        .overlay(alignment: .top) {
            if index == Self.dotlessIIndex { dot }
        }
    }

    /// Huellita de la "i", también con borde.
    private var dot: some View {
        let paw = IconlyImage(.paw, style: .bold, size: Self.size * 0.3)
        return ZStack {
            ForEach(0..<12, id: \.self) { step in
                let angle = Double(step) / 12 * 2 * .pi
                paw.foregroundStyle(Self.outline)
                    .offset(x: cos(angle) * Self.size * 0.06, y: sin(angle) * Self.size * 0.06)
            }
            paw.foregroundStyle(.white)
        }
        .rotationEffect(.degrees(dotRotation))
        .offset(y: Self.size * 0.08)
    }

    private func run() async {
        let start = ContinuousClock.now
        func at(_ seconds: Double) async {
            try? await Task.sleep(until: start + .milliseconds(Int(seconds * 1000)), clock: .continuous)
        }

        if reduceMotion {
            withAnimation(.easeOut(duration: 0.3)) {
                visibleLetters = Self.letters.count
                taglineShown = true
            }
            await at(1.0)
            withAnimation(.easeOut(duration: 0.3)) { fadedOut = true }
            await at(1.3)
            onFinish()
            return
        }

        // 1. "Pawkit" aparece letra por letra con rebote (después del primer cuadro de la app).
        for index in Self.letters.indices {
            await at(0.6 + Double(index) * 0.1)
            withAnimation(.spring(duration: 0.35, bounce: 0.55)) { visibleLetters = index + 1 }
        }
        await at(1.25)
        withAnimation(.easeOut(duration: 0.4)) { taglineShown = true }

        // 2. La huellita de la "i" se balancea.
        await at(1.35)
        withAnimation(.easeInOut(duration: 0.2)) { dotRotation = -14 }
        await at(1.55)
        withAnimation(.easeInOut(duration: 0.15)) { dotRotation = 14 }
        await at(1.7)
        withAnimation(.spring(duration: 0.3, bounce: 0.5)) { dotRotation = 0 }

        // 3. Todo se desvanece hacia la app.
        await at(2.4)
        withAnimation(.easeIn(duration: 0.4)) { fadedOut = true }
        await at(2.8)
        onFinish()
    }
}

#Preview {
    SplashView {}
}
