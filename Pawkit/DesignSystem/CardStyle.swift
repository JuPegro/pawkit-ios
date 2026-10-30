import SwiftUI

extension View {
    /// Estilo de tarjeta de Pawkit: borde gris suave (o el color que se indique) y sombra sutil.
    func cardStyle<S: InsettableShape>(
        in shape: S,
        border: Color = Color(.systemGray4).opacity(0.7),
        borderWidth: CGFloat = 1
    ) -> some View {
        clipShape(shape)
            .overlay(shape.strokeBorder(border, lineWidth: borderWidth))
            .shadow(color: .black.opacity(0.03), radius: 10, y: 3)
    }

    func cardStyle(cornerRadius: CGFloat) -> some View {
        cardStyle(in: RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
    }
}
