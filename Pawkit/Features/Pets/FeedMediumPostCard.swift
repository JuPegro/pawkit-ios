import SwiftUI

/// Publicación de adopción en tamaño mediano (dos por pantalla): foto de portada, nombre y raza
/// arriba, y edad, sexo y tamaño abajo sobre un desenfoque progresivo.
struct FeedMediumPostCard: View {
    let post: FeedPost
    var onOpen: () -> Void = {}

    @State private var isSaved = false
    @State private var isOnScreen = false

    @Environment(\.isTabActive) private var isTabActive
    @Environment(\.scenePhase) private var scenePhase

    /// Alto (en puntos, desde abajo) que se desenfoca.
    private static let blurHeight: CGFloat = 110

    var body: some View {
        GeometryReader { proxy in
            let blurStart = max(0.3, 1 - Self.blurHeight / max(proxy.size.height, 1))
            cover
                .progressiveBlur(from: blurStart, maxRadius: 24)
                .overlay {
                    LinearGradient(stops: [
                        .init(color: .black.opacity(0.35), location: 0),
                        .init(color: .clear, location: 0.3),
                        .init(color: .clear, location: blurStart - 0.1),
                        .init(color: .black.opacity(0.55), location: 1),
                    ], startPoint: .top, endPoint: .bottom)
                    .allowsHitTesting(false)
                }
                .overlay(alignment: .topLeading) { header }
                .overlay(alignment: .bottomLeading) { footer }
                .contentShape(Rectangle())
                .onTapGesture(perform: onOpen)
        }
        .cardStyle(cornerRadius: 28)
        .tracksOnScreen($isOnScreen)
        .accessibilityElement(children: .contain)
        .accessibilityAddTraits(.isButton)
    }

    /// Portada: el video de la publicación (si hay) se reproduce con la tarjeta a la vista;
    /// si no, la primera foto del perfil.
    @ViewBuilder
    private var cover: some View {
        if let video = post.slides.compactMap(\.video).first {
            LoopingVideoView(resource: video, isPlaying: isOnScreen && isTabActive && scenePhase == .active)
        } else if let photo = post.pet?.profile?.photos.first {
            Color.clear.overlay { Image(photo).resizable().scaledToFill().allowsHitTesting(false) }.clipped()
        } else {
            LinearGradient(colors: post.slides.first?.colors ?? [Theme.green],
                           startPoint: .topLeading, endPoint: .bottomTrailing)
        }
    }

    private var header: some View {
        HStack(alignment: .top) {
            if let pet = post.pet {
                VStack(alignment: .leading, spacing: 1) {
                    Text(verbatim: pet.name)
                        .font(.system(size: 24, weight: .bold, design: .rounded))
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                    Text("\(Text(pet.breed)) · \(Text(post.date, format: .relative(presentation: .named)))")
                        .font(.subheadline.weight(.medium))
                        .opacity(0.85)
                        .lineLimit(1)
                }
            }
            Spacer(minLength: 8)
            Button {
                withAnimation(.snappy) { isSaved.toggle() }
            } label: {
                IconlyImage(.heart, style: isSaved ? .bold : .light, size: 20)
                    .foregroundStyle(isSaved ? .pink : .white)
                    .frame(width: 40, height: 40)
                    .background(.white.opacity(0.12), in: Circle())
                    .overlay(Circle().strokeBorder(.white.opacity(0.7), lineWidth: 1))
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Text(isSaved ? "Saved" : "Save"))
            .sensoryFeedback(.selection, trigger: isSaved)
        }
        .foregroundStyle(.white)
        .padding(16)
    }

    @ViewBuilder
    private var footer: some View {
        if let pet = post.pet {
            HStack(spacing: 6) {
                IconlyImage(.location, style: .bold, size: 13)
                Text(verbatim: pet.location)
                    .lineLimit(1)
                Spacer(minLength: 8)
                HStack(spacing: 6) {
                    pill(pet.age)
                    pill(Text(pet.sex.title))
                    pill(Text(pet.size.title))
                }
            }
            .font(.footnote.weight(.semibold))
            .foregroundStyle(.white)
            .padding(16)
        }
    }

    private func pill(_ text: Text) -> some View {
        text
            .lineLimit(1)
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(.white.opacity(0.1), in: Capsule())
            .overlay(Capsule().strokeBorder(.white.opacity(0.6), lineWidth: 1))
    }
}
