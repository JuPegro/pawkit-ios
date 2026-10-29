import SwiftUI

/// Splash animado: huellas que caminan al centro, el logo entra girando, aparece "Pawkit"
/// letra por letra y al final la huella se abre como ventana hacia la app.
struct SplashView: View {
    var onFinish: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private static let markSize: CGFloat = 76
    private static let markSpacing: CGFloat = 12
    private static let markPopScale: CGFloat = 1.12
    /// Centro de la almohadilla de la huella: el zoom final se hace sobre ella para que
    /// el hueco cubra la pantalla y no quede verde entre los dedos.
    private static let padAnchor = UnitPoint(x: 0.5, y: 0.69)
    private static let letters = ["P", "a", "w", "k", "ı", "t"]
    private static let dotlessIIndex = 4

    /// Huellas del recorrido inicial, relativas al centro (de abajo hacia arriba).
    private static let prints: [(x: CGFloat, y: CGFloat, angle: Double)] = [
        (24, 170, 12), (-22, 115, -12), (24, 60, 12), (-8, 8, -8),
    ]

    @State private var visiblePrints = 0
    @State private var printsFaded = false
    @State private var markShown = false
    @State private var markPopped = false
    @State private var wordmarkShown = false
    @State private var visibleLetters = 0
    @State private var dotRotation = 0.0
    @State private var revealing = false
    @State private var holeScale: CGFloat = 1
    @State private var fadedOut = false
    @State private var wordmarkWidth: CGFloat = 0

    var body: some View {
        ZStack {
            Theme.green

            ForEach(Self.prints.indices, id: \.self) { index in
                let step = Self.prints[index]
                let isVisible = index < visiblePrints && !printsFaded
                IconlyImage(.paw, style: .bold, size: 26)
                    .foregroundStyle(.white.opacity(0.9))
                    .rotationEffect(.degrees(step.angle))
                    .scaleEffect(index < visiblePrints ? 1 : 1.3)
                    .opacity(isVisible ? 1 : 0)
                    .offset(x: step.x, y: step.y)
            }

            HStack(spacing: Self.markSpacing) {
                mark
                wordmark
                    .background {
                        GeometryReader { proxy in
                            Color.clear.onAppear { wordmarkWidth = proxy.size.width }
                        }
                    }
            }
            // Con la marca oculta el logo queda centrado; al mostrarla se desliza a la izquierda.
            .offset(x: wordmarkShown ? 0 : (wordmarkWidth + Self.markSpacing) / 2)
        }
        .ignoresSafeArea()
        .mask { revealMask }
        .opacity(fadedOut ? 0 : 1)
        .allowsHitTesting(!revealing)
        .accessibilityElement()
        .accessibilityLabel(Text(verbatim: "Pawkit"))
        .task { await run() }
    }

    private var mark: some View {
        IconlyImage(.paw, style: .bold, size: Self.markSize)
            .foregroundStyle(.white)
            .rotationEffect(.degrees(markShown ? 0 : 62))
            .scaleEffect(markPopped ? Self.markPopScale : 1)
            .opacity(markShown && !revealing ? 1 : 0)
    }

    private var wordmark: some View {
        HStack(spacing: 0) {
            ForEach(Self.letters.indices, id: \.self) { index in
                let isVisible = index < visibleLetters
                Text(Self.letters[index])
                    .font(.system(size: 50, weight: .heavy, design: .rounded))
                    .foregroundStyle(.white)
                    .overlay(alignment: .top) {
                        if index == Self.dotlessIIndex {
                            IconlyImage(.paw, style: .bold, size: 15)
                                .foregroundStyle(Theme.highlight)
                                .rotationEffect(.degrees(dotRotation))
                                .offset(y: 4)
                        }
                    }
                    .scaleEffect(isVisible ? 1 : 0.01, anchor: .bottom)
                    .opacity(isVisible ? 1 : 0)
            }
        }
    }

    /// Todo opaco salvo un hueco con forma de huella que crece y deja ver la app.
    private var revealMask: some View {
        Rectangle()
            .overlay {
                if revealing {
                    IconlyImage(.paw, style: .bold, size: Self.markSize)
                        .scaleEffect(holeScale * Self.markPopScale, anchor: Self.padAnchor)
                        .blendMode(.destinationOut)
                }
            }
            .compositingGroup()
            .ignoresSafeArea()
    }

    private func run() async {
        let start = ContinuousClock.now
        func at(_ seconds: Double) async {
            try? await Task.sleep(until: start + .milliseconds(Int(seconds * 1000)), clock: .continuous)
        }

        if reduceMotion {
            withAnimation(.easeOut(duration: 0.3)) {
                markShown = true
                wordmarkShown = true
                visibleLetters = Self.letters.count
            }
            await at(1.0)
            withAnimation(.easeOut(duration: 0.3)) { fadedOut = true }
            await at(1.3)
            onFinish()
            return
        }

        // 1. Huellas caminando hacia el centro.
        for (index, time) in [0.07, 0.22, 0.40, 0.63].enumerated() {
            await at(time)
            withAnimation(.spring(duration: 0.2, bounce: 0.5)) { visiblePrints = index + 1 }
        }

        // 2. Las huellas se van y el logo entra girando.
        await at(0.70)
        withAnimation(.easeOut(duration: 0.1)) { printsFaded = true }
        withAnimation(.spring(duration: 0.3, bounce: 0.35)) { markShown = true }
        await at(0.90)
        withAnimation(.spring(duration: 0.25, bounce: 0.5)) { markPopped = true }

        // 3. El logo se corre y "Pawkit" aparece letra por letra.
        await at(1.00)
        withAnimation(.spring(duration: 0.4, bounce: 0.35)) { wordmarkShown = true }
        for index in Self.letters.indices {
            await at(1.0 + Double(index) * 0.05)
            withAnimation(.spring(duration: 0.3, bounce: 0.55)) { visibleLetters = index + 1 }
        }

        // 4. La huellita de la "i" se balancea.
        await at(1.35)
        withAnimation(.easeInOut(duration: 0.2)) { dotRotation = -12 }
        await at(1.55)
        withAnimation(.easeInOut(duration: 0.15)) { dotRotation = 12 }
        await at(1.70)
        withAnimation(.spring(duration: 0.3, bounce: 0.5)) { dotRotation = 0 }

        // 5. Salen las letras en orden inverso y el logo vuelve al centro.
        for index in Self.letters.indices.reversed() {
            await at(2.1 + Double(Self.letters.count - 1 - index) * 0.03)
            withAnimation(.easeIn(duration: 0.12)) { visibleLetters = index }
        }
        await at(2.28)
        withAnimation(.spring(duration: 0.3, bounce: 0.25)) { wordmarkShown = false }

        // 6. La huella se abre como ventana hacia la app.
        await at(2.6)
        revealing = true
        withAnimation(.easeIn(duration: 0.4)) { holeScale = 60 }
        await at(3.0)
        onFinish()
    }
}

#Preview {
    SplashView {}
}
