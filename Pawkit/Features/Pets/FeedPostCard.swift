import SwiftUI

/// Publicación de adopción a pantalla completa: la imagen ocupa toda la tarjeta y la parte de abajo
/// se desenfoca de forma progresiva con un degradado oscuro encima, donde va la información.
/// Variante con kit: en lugar del texto y los datos, una tira de productos para recibir a la mascota.
struct FeedPostCard: View {
    let post: FeedPost
    /// Al tocar la imagen se abre el perfil completo.
    var onOpen: () -> Void = {}

    @State private var page = 0
    @State private var captionExpanded = false
    @State private var isSaved = false
    @State private var isOnScreen = false
    @State private var savedProducts: Set<Product.ID> = []
    @State private var addedCount = 0

    @Environment(CartStore.self) private var cart

    @Environment(\.isTabActive) private var isTabActive
    @Environment(\.scenePhase) private var scenePhase

    /// El video solo corre con la tarjeta a la vista, en la pestaña activa y la app en primer plano.
    private var isFocused: Bool {
        isOnScreen && isTabActive && scenePhase == .active
    }

    /// Alto (en puntos, desde abajo) que se desenfoca: lo justo para el contenido inferior.
    private static let blurHeight: CGFloat = 190

    private var hasKit: Bool { !post.kit.isEmpty }

    var body: some View {
        GeometryReader { proxy in
            // Con kit la imagen queda nítida y solo se oscurece abajo, como una vitrina.
            let blurStart = hasKit ? 1 : max(0.4, 1 - Self.blurHeight / max(proxy.size.height, 1))
            carousel(blurStart: blurStart)
                .overlay {
                    // Degradado oscuro sobre la parte desenfocada para el contraste del texto blanco.
                    LinearGradient(stops: [
                        .init(color: .black.opacity(0), location: hasKit ? 0.45 : blurStart - 0.08),
                        .init(color: .black.opacity(hasKit ? 0.65 : 0.55), location: 1),
                    ], startPoint: .top, endPoint: .bottom)
                    .allowsHitTesting(false)
                }
                .overlay(alignment: .top) { header }
                .overlay(alignment: .bottom) {
                    if hasKit { kitFooter } else { footer }
                }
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
        .contentShape(Rectangle())
        .onTapGesture(perform: onOpen)
        .accessibilityAddTraits(.isButton)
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

    /// Pie de la variante con kit: tira de productos y título con flecha al perfil.
    private var kitFooter: some View {
        VStack(alignment: .leading, spacing: 14) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(post.kit) { product in kitTile(product) }
                }
            }
            .contentMargins(.horizontal, 16, for: .scrollContent)

            HStack {
                Text("\(post.pet?.name ?? "")'s starter kit")
                    .font(.system(size: 28, weight: .bold, design: .rounded))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                Spacer(minLength: 12)
                Button(action: onOpen) {
                    IconlyImage(.arrowRight, size: 22)
                        .frame(width: 48, height: 48)
                        .background(.white.opacity(0.25), in: Circle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Text("Open profile"))
            }
            .foregroundStyle(.white)
            .padding(.horizontal, 20)
        }
        .padding(.bottom, 20)
        .sensoryFeedback(.increase, trigger: addedCount)
    }

    private func kitTile(_ product: Product) -> some View {
        let isSaved = savedProducts.contains(product.id)
        return Button {
            cart.add(product)
            addedCount += 1
        } label: {
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .fill(.white)
                .frame(width: 160, height: 160)
                .overlay {
                    Image(systemName: product.symbol)
                        .font(.system(size: 50))
                        .foregroundStyle(product.tint)
                        .offset(y: 6)
                }
                .overlay(alignment: .topLeading) {
                    HStack(spacing: 4) {
                        Text(verbatim: product.price.pesos)
                        if let original = product.originalPrice {
                            Text(verbatim: original.pesos)
                                .strikethrough()
                                .opacity(0.7)
                        }
                    }
                    .font(.caption.weight(.semibold))
                    .lineLimit(1)
                    .fixedSize()
                    .foregroundStyle(.white)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(.black.opacity(0.3), in: Capsule())
                    .padding(8)
                }
        }
        .buttonStyle(.plain)
        .overlay(alignment: .bottomTrailing) {
            Button {
                withAnimation(.snappy) {
                    if isSaved { savedProducts.remove(product.id) } else { savedProducts.insert(product.id) }
                }
            } label: {
                IconlyImage(.heart, style: isSaved ? .bold : .light, size: 18)
                    .foregroundStyle(isSaved ? .pink : .white)
                    .frame(width: 36, height: 36)
                    .background(.black.opacity(0.25), in: Circle())
            }
            .buttonStyle(.plain)
            .padding(10)
            .accessibilityLabel(Text(isSaved ? "Saved" : "Save"))
            .sensoryFeedback(.selection, trigger: isSaved)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(Text("\(product.name), \(product.price.pesos)"))
        .accessibilityHint(Text("Adds to cart"))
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
            stat("Age", value: pet.age)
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
        } else if let photo = slide.photo {
            Color.clear.overlay { Image(photo).resizable().scaledToFill() }.clipped()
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

