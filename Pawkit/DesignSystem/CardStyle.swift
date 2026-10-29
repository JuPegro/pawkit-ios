import SwiftUI

extension View {
    /// Estilo de tarjeta de Pawkit: borde gris suave y sombra sutil.
    func cardStyle<S: InsettableShape>(in shape: S) -> some View {
        clipShape(shape)
            .overlay(shape.strokeBorder(Color(.separator).opacity(0.35), lineWidth: 1))
            .shadow(color: .black.opacity(0.05), radius: 8, y: 2)
    }

    func cardStyle(cornerRadius: CGFloat) -> some View {
        cardStyle(in: RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
    }
}
