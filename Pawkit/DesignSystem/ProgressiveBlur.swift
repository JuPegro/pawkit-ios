import SwiftUI

extension View {
    /// Desenfoque progresivo hacia abajo: nítido hasta `start` (fracción de la altura) y cada vez
    /// más borroso hasta el borde. Se arma con copias de la vista, cada una más desenfocada y
    /// enmascarada con un degradado, porque SwiftUI no tiene un desenfoque variable propio.
    func progressiveBlur(from start: CGFloat = 0.5, maxRadius: CGFloat = 24, steps: Int = 3) -> some View {
        ZStack {
            self
            ForEach(1...steps, id: \.self) { step in
                let fraction = CGFloat(step) / CGFloat(steps)
                let previous = CGFloat(step - 1) / CGFloat(steps)
                self
                    .blur(radius: maxRadius * fraction, opaque: true)
                    .mask(LinearGradient(stops: [
                        .init(color: .clear, location: start + (1 - start) * previous),
                        .init(color: .black, location: start + (1 - start) * fraction),
                    ], startPoint: .top, endPoint: .bottom))
            }
        }
    }
}
