import SwiftUI

/// Logo de Pawkit: la huella y "Pawkit" en letra redondeada, con una huellita como punto de la
/// "i". Es el mismo que arma la animación del splash. Con `outline` las letras llevan un borde
/// grueso (por ejemplo, blanco con borde verde sobre un fondo claro).
struct PawkitLogo: View {
    /// Alto de la letra; la huella y el punto de la "i" se escalan con él.
    var size: CGFloat = 50
    var color: Color = .white
    var dotColor: Color = Theme.highlight
    var showsMark = true
    /// Borde grueso alrededor de las letras (y de la huellita de la "i").
    var outline: AnyShapeStyle?

    var body: some View {
        HStack(spacing: size * 0.24) {
            if showsMark {
                IconlyImage(.paw, style: .bold, size: size * 1.52)
                    .foregroundStyle(color)
            }
            if let outline {
                ZStack {
                    // El borde: copias de las letras desplazadas en círculo, por detrás.
                    ForEach(0..<16, id: \.self) { step in
                        let angle = Double(step) / 16 * 2 * .pi
                        wordmark(letters: AnyShapeStyle(outline), dot: AnyShapeStyle(outline))
                            .offset(x: cos(angle) * size * 0.09, y: sin(angle) * size * 0.09)
                    }
                    wordmark(letters: AnyShapeStyle(color), dot: AnyShapeStyle(dotColor))
                }
            } else {
                wordmark(letters: AnyShapeStyle(color), dot: AnyShapeStyle(dotColor))
            }
        }
        .accessibilityElement()
        .accessibilityLabel(Text(verbatim: "Pawkit"))
    }

    private func wordmark(letters: AnyShapeStyle, dot: AnyShapeStyle) -> some View {
        HStack(spacing: 0) {
            Text(verbatim: "Pawk")
            Text(verbatim: "ı")
                .overlay(alignment: .top) {
                    IconlyImage(.paw, style: .bold, size: size * 0.3)
                        .foregroundStyle(dot)
                        .offset(y: size * 0.08)
                }
            Text(verbatim: "t")
        }
        .font(.system(size: size, weight: .heavy, design: .rounded))
        .foregroundStyle(letters)
    }
}

#Preview {
    VStack(spacing: 40) {
        PawkitLogo()
            .padding()
            .background(Theme.green)
        PawkitLogo(size: 44, dotColor: .white, showsMark: false,
                   outline: AnyShapeStyle(LinearGradient(colors: [Theme.green, Theme.greenDark],
                                                         startPoint: .top, endPoint: .bottom)))
    }
}
