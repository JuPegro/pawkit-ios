import SwiftUI

/// Fondo de marca (login y splash). Forma → degradado → desenfoque: un arco blanco sobre
/// franjas verdes, desenfocado.
struct PawkitGradientBackground: View {
    /// Verdes de la marca (también se usan en otros degradados de la app).
    static let greens: [Color] = [
        Color(red: 0.62, green: 0.86, blue: 0.80),
        Color(red: 0.80, green: 0.94, blue: 0.84),
        Color(red: 0.86, green: 0.95, blue: 0.68),
        Color(red: 0.55, green: 0.82, blue: 0.62),
        Color(red: 0.72, green: 0.90, blue: 0.86),
    ]

    var body: some View {
        ZStack {
            LinearGradient(colors: Self.greens, startPoint: .leading, endPoint: .trailing)
            // Solo el arco se desenfoca: su borde se funde con los verdes.
            ArchShape()
                .fill(.white)
                .blur(radius: 60)
            // Base blanca para que el desenfoque no deje ver verde en las esquinas de abajo.
            LinearGradient(stops: [
                .init(color: .white.opacity(0), location: 0.55),
                .init(color: .white, location: 0.8),
            ], startPoint: .top, endPoint: .bottom)
        }
        .ignoresSafeArea()
    }
}

/// Arco con forma de parábola que nace en las esquinas inferiores y llega a ~40% de la altura.
private struct ArchShape: Shape {
    var peak: CGFloat = 0.38

    func path(in rect: CGRect) -> Path {
        // En una curva cuadrática el punto más alto es (inicio + 2·control + fin) / 4.
        let control = 2 * (rect.height * peak) - rect.height
        var path = Path()
        path.move(to: CGPoint(x: rect.minX - rect.width * 0.12, y: rect.maxY))
        path.addQuadCurve(to: CGPoint(x: rect.maxX + rect.width * 0.12, y: rect.maxY),
                          control: CGPoint(x: rect.midX, y: control))
        path.closeSubpath()
        return path
    }
}
