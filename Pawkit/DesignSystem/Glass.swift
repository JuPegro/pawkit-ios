import SwiftUI

extension View {
    /// Liquid Glass en iOS 26+, material translúcido en versiones anteriores.
    /// Con `id` y `namespace`, dentro de un `GlassGroup`, el vidrio se transforma entre piezas
    /// al aparecer o desaparecer (en iOS 26).
    @ViewBuilder
    func glassBackground<S: Shape>(
        in shape: S,
        tint: Color? = nil,
        id: String? = nil,
        namespace: Namespace.ID? = nil
    ) -> some View {
        if #available(iOS 26.0, *) {
            // Sin `.interactive()`: deforma el vidrio al tocar y la barra parece moverse.
            let glass: Glass = tint.map { .regular.tint($0) } ?? .regular
            if let id, let namespace {
                glassEffect(glass, in: shape)
                    .glassEffectID(id, in: namespace)
            } else {
                glassEffect(glass, in: shape)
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
