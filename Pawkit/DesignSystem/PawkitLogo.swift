import SwiftUI

/// Logo de Pawkit: la huella y "Pawkit" en letra redondeada, con una huellita amarilla como
/// punto de la "i". Es el mismo que arma la animación del splash.
struct PawkitLogo: View {
    /// Alto de la letra; la huella y el punto de la "i" se escalan con él.
    var size: CGFloat = 50
    var color: Color = .white
    var dotColor: Color = Theme.highlight

    var body: some View {
        HStack(spacing: size * 0.24) {
            IconlyImage(.paw, style: .bold, size: size * 1.52)
                .foregroundStyle(color)
            HStack(spacing: 0) {
                Text(verbatim: "Pawk")
                Text(verbatim: "ı")
                    .overlay(alignment: .top) {
                        IconlyImage(.paw, style: .bold, size: size * 0.3)
                            .foregroundStyle(dotColor)
                            .offset(y: size * 0.08)
                    }
                Text(verbatim: "t")
            }
            .font(.system(size: size, weight: .heavy, design: .rounded))
            .foregroundStyle(color)
        }
        .accessibilityElement()
        .accessibilityLabel(Text(verbatim: "Pawkit"))
    }
}

#Preview {
    VStack(spacing: 40) {
        PawkitLogo()
            .padding()
            .background(Theme.green)
        PawkitLogo(size: 40, color: Theme.greenDark)
    }
}
