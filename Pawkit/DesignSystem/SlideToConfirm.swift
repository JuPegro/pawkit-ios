import SwiftUI

/// Barra de vidrio para confirmar deslizando la huellita verde hasta la meta, para acciones
/// que no deben hacerse con un toque accidental. Pensada para ir sobre una foto.
struct SlideToConfirm: View {
    /// Solo para accesibilidad: la barra muestra flechas, no texto.
    let title: LocalizedStringKey
    let action: () -> Void

    private static let height: CGFloat = 86
    private static let inset: CGFloat = 6
    /// Proporción como la del diseño: unas tres veces más ancha que alta, no de lado a lado.
    private static let maxWidth: CGFloat = 272
    private static var knob: CGFloat { height - inset * 2 }

    @State private var offset: CGFloat = 0
    @State private var done = false
    @State private var hint = false

    var body: some View {
        GeometryReader { proxy in
            let travel = max(0, proxy.size.width - Self.knob - Self.inset * 2)
            let progress = travel > 0 ? offset / travel : 0

            ZStack(alignment: .leading) {
                Capsule()
                    .fill(.black.opacity(0.5))
                    .glassBackground(in: Capsule())
                    .overlay(Capsule().strokeBorder(.white.opacity(0.25), lineWidth: 1))

                // Flechas que invitan a deslizar.
                HStack(spacing: -4) {
                    Image(systemName: "chevron.right")
                        .opacity(hint ? 1 : 0.35)
                    Image(systemName: "chevron.right")
                        .opacity(hint ? 0.35 : 1)
                }
                .font(.subheadline.weight(.bold))
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .opacity(1 - progress * 1.5)

                // Meta: la huellita de destino.
                IconlyImage(.paw, style: .bold, size: 26)
                    .foregroundStyle(.white)
                    .frame(width: Self.knob, height: Self.knob)
                    .background(.white.opacity(0.22 + progress * 0.3), in: Circle())
                    .frame(maxWidth: .infinity, alignment: .trailing)
                    .padding(.trailing, Self.inset)

                IconlyImage(.paw, style: .bold, size: 26)
                    .foregroundStyle(.white)
                    .frame(width: Self.knob, height: Self.knob)
                    .background(LinearGradient(colors: [Theme.green, Theme.greenDark],
                                               startPoint: .topLeading, endPoint: .bottomTrailing), in: Circle())
                    .shadow(color: .black.opacity(0.18), radius: 6, y: 3)
                    .scaleEffect(done ? 1.06 : 1)
                    .offset(x: Self.inset + offset)
                    .gesture(
                        DragGesture()
                            .onChanged { value in
                                guard !done else { return }
                                offset = min(max(0, value.translation.width), travel)
                            }
                            .onEnded { _ in
                                guard !done else { return }
                                if offset > travel * 0.85 {
                                    withAnimation(.snappy) {
                                        offset = travel
                                        done = true
                                    }
                                    action()
                                } else {
                                    withAnimation(.spring(duration: 0.4, bounce: 0.35)) { offset = 0 }
                                }
                            }
                    )
            }
        }
        .frame(maxWidth: Self.maxWidth)
        .frame(height: Self.height)
        .sensoryFeedback(.success, trigger: done)
        .onAppear {
            withAnimation(.easeInOut(duration: 0.8).repeatForever()) { hint = true }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(title))
        .accessibilityAddTraits(.isButton)
        .accessibilityAction {
            guard !done else { return }
            done = true
            action()
        }
    }
}

#Preview {
    SlideToConfirm(title: "Slide to accept") {}
        .padding()
        .background(.blue.gradient)
}
