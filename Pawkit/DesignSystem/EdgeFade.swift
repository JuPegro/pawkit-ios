import SwiftUI

/// Desvanecido para los bordes con elementos flotantes (encabezado y barra): el contenido que
/// pasa por debajo se desenfoca y se funde con el fondo en vez de cortarse de golpe.
struct EdgeFade: View {
    var edge: VerticalEdge
    var color: Color = Color(.systemBackground)
    /// Fracción de la altura (desde el borde) en la que el desvanecido ya es transparente.
    var reach: CGFloat = 1

    private var start: UnitPoint { edge == .top ? .top : .bottom }
    private var end: UnitPoint { edge == .top ? .bottom : .top }

    var body: some View {
        ZStack {
            Rectangle()
                .fill(.ultraThinMaterial)
                .mask(LinearGradient(stops: [
                    .init(color: .black.opacity(0.8), location: 0),
                    .init(color: .black.opacity(0.3), location: reach * 0.5),
                    .init(color: .clear, location: reach),
                ], startPoint: start, endPoint: end))
            LinearGradient(stops: [
                .init(color: color.opacity(0.85), location: 0),
                .init(color: color.opacity(0.4), location: reach * 0.4),
                .init(color: color.opacity(0), location: reach),
            ], startPoint: start, endPoint: end)
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}
