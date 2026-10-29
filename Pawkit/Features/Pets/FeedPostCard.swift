import SwiftUI

/// Publicación de adopción a pantalla completa: la imagen ocupa toda la tarjeta y la parte de abajo
/// se desenfoca de forma progresiva con un degradado oscuro encima, donde va la información.
struct FeedPostCard: View {
    let post: FeedPost

    @State private var page = 0
    @State private var captionExpanded = false
    @State private var isSaved = false
    @State private var isOnScreen = false

    @Environment(\.isTabActive) private var isTabActive
    @Environment(\.scenePhase) private var scenePhase

    /// El video solo corre con la tarjeta a la vista, en la pestaña activa y la app en primer plano.
    private var isFocused: Bool {
        isOnScreen && isTabActive && scenePhase == .active
    }

    /// Alto (en puntos, desde abajo) que se desenfoca: lo justo para el contenido inferior.
    private static let blurHeight: CGFloat = 190

    var body: some View {
        GeometryReader { proxy in
            let blurStart = max(0.4, 1 - Self.blurHeight / max(proxy.size.height, 1))
            carousel(blurStart: blurStart)
                .overlay {
                    // Degradado oscuro sobre la parte desenfocada para el contraste del texto blanco.
                    LinearGradient(stops: [
                        .init(color: .black.opacity(0), location: blurStart - 0.08),
                        .init(color: .black.opacity(0.55), location: 1),
                    ], startPoint: .top, endPoint: .bottom)
                    .allowsHitTesting(false)
                }
                .overlay(alignment: .top) { header }
                .overlay(alignment: .bottom) { footer }
        }
        .cardStyle(cornerRadius: 28)
        .tracksOnScreen($isOnScreen)
    }

    private func carousel(blurStart: CGFloat) -> some View {
        TabView(selection: $page) {
            ForEach(Array(post.slides.enumerated()), id: \.element.id) { index, slide in
                FeedSlideView(slide: slide, isPlaying: isFocused && page == index)
                    .progressiveBlur(from: blurStart, maxRadius: 28)
                    .tag(index)
            }
        }
        .tabViewStyle(.page(indexDisplayMode: .never))
    }

    /// Arriba va la mascota en adopción (nombre, raza, fecha y ubicación); sin mascota, quien publica.
    private var header: some View {
        HStack(alignment: .top) {
            headerInfo
            Spacer(minLength: 12)
            saveButton
        }
        .padding(16)
        .background(LinearGradient(colors: [.black.opacity(0.35), .clear],
                                   startPoint: .top, endPoint: .bottom))
    }

    private var headerInfo: some View {
        VStack(alignment: .leading, spacing: 1) {
            if let pet = post.pet {
                Text(verbatim: pet.name)
                    .font(.system(size: 28, weight: .bold, design: .rounded))
                Text("\(Text(pet.breed)) · \(Text(post.date, format: .relative(presentation: .named)))")
                    .font(.subheadline.weight(.medium))
                    .opacity(0.85)
                HStack(spacing: 4) {
                    IconlyImage(.location, style: .bold, size: 14)
                    Text(verbatim: pet.location)
                }
                .font(.subheadline)
                .opacity(0.85)
                .padding(.top, 2)
            } else {
                Text(verbatim: post.author.name)
                    .font(.headline)
                Text(post.date, format: .relative(presentation: .named))
                    .font(.subheadline)
                    .opacity(0.8)
            }
        }
        .foregroundStyle(.white)
    }

    private var footer: some View {
        VStack(alignment: .leading, spacing: 12) {
            if post.slides.count > 1 {
                HStack(spacing: 6) {
                    ForEach(post.slides.indices, id: \.self) { index in
                        Circle()
                            .fill(.white.opacity(index == page ? 1 : 0.45))
                            .frame(width: 7, height: 7)
                    }
                }
                .frame(maxWidth: .infinity)
            }

            Group {
                caption
                if let pet = post.pet {
                    profile(of: pet)
                }
            }
            .padding(.horizontal, 16)
        }
        .padding(.bottom, 16)
    }

    private var caption: some View {
        Button {
            withAnimation(.snappy) { captionExpanded.toggle() }
        } label: {
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text(post.caption)
                    .lineLimit(captionExpanded ? nil : 1)
                    .multilineTextAlignment(.leading)
                if !captionExpanded {
                    Text("more").opacity(0.7)
                }
            }
            .font(.body)
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .buttonStyle(.plain)
    }

    /// Recuadro con borde blanco: edad, sexo y tamaño.
    private func profile(of pet: FeedPet) -> some View {
        HStack(spacing: 0) {
            stat("Age", value: Text("\(pet.ageInYears) years"))
            statDivider
            stat("Sex", value: Text(pet.sex.title))
            statDivider
            stat("Size", value: Text(pet.size.title))
        }
        .padding(.vertical, 10)
        .foregroundStyle(.white)
        .background(.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous)
            .strokeBorder(.white.opacity(0.7), lineWidth: 1))
    }

    private func stat(_ title: LocalizedStringKey, value: Text) -> some View {
        VStack(spacing: 2) {
            Text(title)
                .font(.caption)
                .opacity(0.8)
            value
                .font(.subheadline.weight(.semibold))
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
    }

    private var statDivider: some View {
        Rectangle()
            .fill(.white.opacity(0.5))
            .frame(width: 1, height: 28)
    }

    private var saveButton: some View {
        Button {
            withAnimation(.snappy) { isSaved.toggle() }
        } label: {
            IconlyImage(.heart, style: isSaved ? .bold : .light, size: 22)
                .foregroundStyle(isSaved ? .pink : .white)
                .frame(width: 44, height: 44)
                .background(.white.opacity(0.12), in: Circle())
                .overlay(Circle().strokeBorder(.white.opacity(0.7), lineWidth: 1))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(isSaved ? "Saved" : "Save"))
        .sensoryFeedback(.selection, trigger: isSaved)
    }
}

/// Imagen de la publicación: un video o, si no hay, una ilustración.
private struct FeedSlideView: View {
    let slide: FeedSlide
    var isPlaying = true

    var body: some View {
        if let video = slide.video {
            LoopingVideoView(resource: video, isPlaying: isPlaying)
        } else {
            illustration
        }
    }

    private var illustration: some View {
        ZStack {
            LinearGradient(colors: slide.colors, startPoint: .topLeading, endPoint: .bottomTrailing)

            IconlyImage(.paw, style: .bold, size: 140)
                .foregroundStyle(.white.opacity(0.12))
                .rotationEffect(.degrees(-20))
                .offset(x: 120, y: -150)
            IconlyImage(.paw, style: .bold, size: 110)
                .foregroundStyle(.white.opacity(0.1))
                .rotationEffect(.degrees(18))
                .offset(x: -110, y: 170)

            // Ilustración y título en la mitad superior, que queda nítida.
            VStack(spacing: 8) {
                Image(systemName: slide.symbol)
                    .font(.system(size: 120, weight: .bold))
                    .foregroundStyle(.white.opacity(0.95))
                    .shadow(color: .black.opacity(0.15), radius: 20, y: 10)
                if let headline = slide.headline {
                    Text(headline)
                        .font(.system(size: 36, weight: .black, design: .rounded))
                    if let subheadline = slide.subheadline {
                        Text(subheadline)
                            .font(.title3.weight(.heavy).italic())
                    }
                }
            }
            .foregroundStyle(.white)
            .shadow(color: .black.opacity(0.15), radius: 6, y: 3)
            .frame(maxHeight: .infinity, alignment: .top)
            .padding(.top, 90)
        }
    }
}

private extension View {
    /// Marca si la vista está mayormente visible dentro del scroll. En iOS 17 se aproxima con
    /// aparecer/desaparecer.
    @ViewBuilder
    func tracksOnScreen(_ isOnScreen: Binding<Bool>) -> some View {
        if #available(iOS 18.0, *) {
            onScrollVisibilityChange(threshold: 0.6) { isOnScreen.wrappedValue = $0 }
        } else {
            onAppear { isOnScreen.wrappedValue = true }
                .onDisappear { isOnScreen.wrappedValue = false }
        }
    }
}
