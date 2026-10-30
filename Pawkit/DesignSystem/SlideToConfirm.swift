import SwiftUI

/// Barra para confirmar deslizando la huellita hasta el otro extremo, para acciones que no deben
/// hacerse con un toque accidental.
struct SlideToConfirm: View {
    let title: LocalizedStringKey
    let action: () -> Void

    private static let height: CGFloat = 56
    private static let inset: CGFloat = 4
    private static var knob: CGFloat { height - inset * 2 }

    @State private var offset: CGFloat = 0
    @State private var done = false

    var body: some View {
        GeometryReader { proxy in
            let travel = max(0, proxy.size.width - Self.knob - Self.inset * 2)
            let progress = travel > 0 ? offset / travel : 0

            ZStack(alignment: .leading) {
                Capsule().fill(Theme.greenDark)

                HStack(spacing: 6) {
                    Text(title)
                        .font(.subheadline.weight(.semibold))
                    Image(systemName: "chevron.right.2")
                        .font(.caption.weight(.bold))
                }
                .foregroundStyle(.white.opacity(0.85))
                .frame(maxWidth: .infinity)
                .padding(.leading, Self.knob)
                .opacity(1 - progress * 1.4)

                // Meta: la huellita de destino.
                IconlyImage(.paw, style: .bold, size: 20)
                    .foregroundStyle(.white)
                    .frame(width: Self.knob, height: Self.knob)
                    .background(.white.opacity(0.18), in: Circle())
                    .frame(maxWidth: .infinity, alignment: .trailing)
                    .padding(.trailing, Self.inset)

                IconlyImage(.paw, style: .bold, size: 20)
                    .foregroundStyle(.black)
                    .frame(width: Self.knob, height: Self.knob)
                    .background(Theme.highlight, in: Circle())
                    .shadow(color: .black.opacity(0.15), radius: 4, y: 2)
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
                                    withAnimation(.snappy) { offset = travel }
                                    done = true
                                    action()
                                } else {
                                    withAnimation(.spring(duration: 0.35, bounce: 0.3)) { offset = 0 }
                                }
                            }
                    )
            }
        }
        .frame(height: Self.height)
        .sensoryFeedback(.success, trigger: done)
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
}
