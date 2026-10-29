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
