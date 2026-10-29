import SwiftUI

extension View {
    /// Liquid Glass en iOS 26+, material translúcido en versiones anteriores.
    @ViewBuilder
    func glassBackground<S: Shape>(in shape: S, tint: Color? = nil) -> some View {
        if #available(iOS 26.0, *) {
            // Sin `.interactive()`: deforma el vidrio al tocar y la barra parece moverse.
            if let tint {
                glassEffect(.regular.tint(tint), in: shape)
            } else {
                glassEffect(.regular, in: shape)
            }
        } else {
            if let tint {
                background(tint, in: shape)
            } else {
                background(.ultraThinMaterial, in: shape)
            }
        }
    }
}

/// Agrupa piezas de vidrio para que en iOS 26 se fundan al acercarse.
struct GlassGroup<Content: View>: View {
    var spacing: CGFloat
    @ViewBuilder var content: Content

    var body: some View {
        if #available(iOS 26.0, *) {
            GlassEffectContainer(spacing: spacing) { content }
        } else {
            content
        }
    }
}
