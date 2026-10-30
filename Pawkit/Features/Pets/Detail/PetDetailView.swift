import SwiftUI

/// Colores del perfil: fondo claro, tarjetas blancas y acentos tomados de las fotos.
enum DetailPalette {
    static let background = Color(.systemGroupedBackground)
    static let surface = Color(.systemBackground)
    static let gold = Color(red: 0.80, green: 0.52, blue: 0.20)
    static let positive = Theme.green
    static let warning = Color(red: 0.76, green: 0.52, blue: 0.04)
    static let negative = Color(red: 0.84, green: 0.27, blue: 0.22)
    static let secondaryText = Color.secondary
    /// Relleno de los recuadros dentro de una tarjeta.
    static let fill = Color.black.opacity(0.045)
    /// Líneas divisorias y partes vacías.
    static let hairline = Color.black.opacity(0.08)
}

/// Perfil de adopción: todo lo que hay que saber de la mascota antes de adoptarla.
struct PetDetailView: View {
    enum Section: CaseIterable, Hashable {
        case overview, gallery, health, personality, adoption

        var title: LocalizedStringResource {
            switch self {
            case .overview: "Overview"
            case .gallery: "Gallery"
            case .health: "Health"
            case .personality: "Personality"
            case .adoption: "Adoption"
            }
        }
    }

    let pet: FeedPet
    let profile: AdoptionProfile
    let coverVideo: String?
    /// Todos los videos de la publicación, para la galería.
    var postVideos: [String] = []

    @State private var isSaved = false
    @State private var applicationStarted = false
    @State private var heroOnScreen = true
    /// Acordeones abiertos; el primero arranca abierto para invitar a explorar.
    @State private var openPanels: Set<DetailPanel> = [.vaccines]
    @State private var heroEdgeColor = DetailPalette.background

    private static let heroHeight: CGFloat = 440
    private static let heroDimming: Double = 0.38
    /// Alto de la zona bajo la portada donde su color se va fundiendo con el fondo.
    private static let heroColorTail: CGFloat = 280

    @Environment(\.isTabActive) private var isTabActive
    @Environment(\.scenePhase) private var scenePhase

    /// Color de la franja inferior visible de la portada, atenuado igual que el video.
    private func sampledHeroEdgeColor() -> Color {
        let poster = coverVideo.flatMap { UIImage(named: "\($0)-poster.jpg") }
            ?? profile.photos.first.flatMap { UIImage(named: $0) }
        // Con "fill" en un marco más ancho que el video se ve el centro; su borde inferior
        // queda cerca del 80% de la imagen.
        guard let color = poster?.averageColor(in: 0.72...0.8) else { return DetailPalette.background }
        var red: CGFloat = 0, green: CGFloat = 0, blue: CGFloat = 0, alpha: CGFloat = 0
        color.getRed(&red, green: &green, blue: &blue, alpha: &alpha)
        let keep = 1 - Self.heroDimming
        return Color(red: red * keep, green: green * keep, blue: blue * keep)
    }

    private var shareMessage: Text {
        Text("Meet \(pet.name), a \(Text(pet.breed)) looking for a home at \(profile.shelter.name). Found on Pawkit.")
    }

    private var daysAtShelter: Int {
        Calendar.current.dateComponents([.day], from: profile.arrivedOn, to: .now).day ?? 0
    }

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(spacing: 14) {
                    hero
                    sectionChips(proxy)
                        .padding(.top, 4)
                        .background(alignment: .top) {
                            // El color del borde de la portada sigue y se desvanece hacia el fondo.
                            LinearGradient(colors: [heroEdgeColor, DetailPalette.background],
                                           startPoint: .top, endPoint: .bottom)
                                .frame(height: Self.heroColorTail)
                                .padding(.top, -14)
                                .allowsHitTesting(false)
                        }

                    VStack(spacing: 28) {
                        OverviewSection(pet: pet, profile: profile)
                            .id(Section.overview)
                        GallerySection(profile: profile, extraVideos: postVideos)
                            .id(Section.gallery)
                        VStack(spacing: 16) {
                            AccordionGroup {
                                HealthSection(profile: profile, openPanels: $openPanels)
                                    .id(Section.health)
                                WeightSection(profile: profile, openPanels: $openPanels)
                                PersonalitySection(profile: profile, openPanels: $openPanels)
                                    .id(Section.personality)
                                AdoptionSection(pet: pet, profile: profile, openPanels: $openPanels)
                                    .id(Section.adoption)
                            }
                            ShelterCard(petName: pet.name, shelter: profile.shelter)
                                .padding(.top, 12)
                            StartAdoptionButton(isStarted: $applicationStarted, fullWidth: true)
                        }
                    }
                    .padding(.horizontal, 16)
                }
                .padding(.bottom, 24)
            }
            .scrollIndicators(.hidden)
            .ignoresSafeArea(edges: .top)
            .background(DetailPalette.background.ignoresSafeArea())
            .reservesTabBarSpace()
        }

        // Sobre la portada la barra es transparente (la portada ya se funde con el fondo arriba);
        // al pasar el contenido por debajo vuelve la barra normal con su desenfoque.
        .toolbarBackground(heroOnScreen ? .hidden : .automatic, for: .navigationBar)
        .navigationBarTitleDisplayMode(.inline)
        .task { heroEdgeColor = sampledHeroEdgeColor() }
        .toolbar {
            // Favorito y compartir en círculos separados; compartir a la derecha.
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    withAnimation(.snappy) { isSaved.toggle() }
                } label: {
                    IconlyImage(.heart, style: isSaved ? .bold : .light, size: 22)
                        .foregroundStyle(isSaved ? .pink : .primary)
                }
                .accessibilityLabel(Text(isSaved ? "Saved" : "Save"))
                .sensoryFeedback(.selection, trigger: isSaved)
            }
            if #available(iOS 26.0, *) {
                ToolbarSpacer(.fixed, placement: .topBarTrailing)
            }
            ToolbarItem(placement: .topBarTrailing) {
                if let photo = profile.photos.first {
                    ShareLink(item: Image(photo),
                              subject: Text(verbatim: pet.name),
                              message: shareMessage,
                              preview: SharePreview(Text(verbatim: pet.name), image: Image(photo))) {
                        Image(systemName: "square.and.arrow.up")
                    }
                    .accessibilityLabel(Text("Share"))
                }
            }
        }
    }

    // MARK: - Hero

    /// Portada: el video de fondo con el nombre encima, más baja que en el feed.
    private var hero: some View {
        ZStack(alignment: .bottom) {
            Group {
                if let coverVideo {
                    LoopingVideoView(resource: coverVideo,
                                     isPlaying: heroOnScreen && isTabActive && scenePhase == .active)
                } else if let photo = profile.photos.first {
                    // La foto rellena sin imponer su ancho (una foto horizontal ensancharía la página).
                    Color.clear.overlay { Image(photo).resizable().scaledToFill().allowsHitTesting(false) }
                }
            }
            .frame(height: Self.heroHeight)
            .frame(maxWidth: .infinity)
            .clipped()
            .tracksOnScreen($heroOnScreen, threshold: 0.35)

            // Video atenuado (como la portada de una tienda) que abajo se funde con su propio
            // color, el mismo que continúa detrás de los accesos rápidos.
            Color.black.opacity(Self.heroDimming)
            LinearGradient(stops: [
                .init(color: heroEdgeColor.opacity(0), location: 0.55),
                .init(color: heroEdgeColor, location: 1),
            ], startPoint: .top, endPoint: .bottom)

            VStack(spacing: 8) {
                Text(verbatim: pet.name)
                    .font(.system(size: 64, weight: .black, design: .rounded))
                    .tracking(-2)
                    // Nombres largos (p. ej. una pareja) se achican en vez de salirse de la pantalla.
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
                    .padding(.horizontal, 16)
                Text("\(Text(pet.breed)) · \(pet.age) · \(Text(pet.sex.title))")
                    .font(.headline)
                HStack(spacing: 6) {
                    IconlyImage(.location, style: .bold, size: 14)
                    Text(verbatim: pet.location)
                    Text(verbatim: "·")
                    Text("\(daysAtShelter) days at the shelter")
                }
                .font(.subheadline)
                .opacity(0.85)

                StartAdoptionButton(isStarted: $applicationStarted, onMedia: true)
                    .padding(.top, 8)
            }
            .foregroundStyle(.white)
            .shadow(color: .black.opacity(0.25), radius: 8, y: 2)
            .padding(.bottom, Self.heroHeight * 0.2 + 8)
        }
        .frame(height: Self.heroHeight)
        .clipped()
    }

    private func sectionChips(_ proxy: ScrollViewProxy) -> some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(Section.allCases, id: \.self) { section in
                    Button {
                        withAnimation(.snappy) {
                            // Abrir el acordeón de la sección antes de ir a ella.
                            switch section {
                            case .health: openPanels.insert(.vaccines)
                            case .personality: openPanels.insert(.personality)
                            case .adoption: openPanels.insert(.adoption)
                            case .overview, .gallery: break
                            }
                            proxy.scrollTo(section, anchor: .top)
                        }
                    } label: {
                        Text(section.title)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.primary)
                            .padding(.horizontal, 16)
                            .frame(height: 40)
                        .background(DetailPalette.surface)
                        .cardStyle(in: Capsule())
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .contentMargins(.horizontal, 16, for: .scrollContent)
        .padding(.bottom, 4)
    }
}

/// Botón principal: inicia la solicitud de adopción (por ahora solo marca el estado).
struct StartAdoptionButton: View {
    @Binding var isStarted: Bool
    var fullWidth = false
    /// Sobre una foto o video: botón blanco.
    var onMedia = false

    var body: some View {
        Button {
            withAnimation(.snappy) { isStarted = true }
        } label: {
            HStack(spacing: 6) {
                if isStarted {
                    Image(systemName: "checkmark")
                }
                Text(isStarted ? "Application started" : "Start adoption")
            }
            .font(.headline)
            .foregroundStyle(onMedia && !isStarted ? .black : .white)
            .padding(.horizontal, onMedia ? 22 : 26)
            .frame(maxWidth: fullWidth ? .infinity : nil)
            .frame(height: onMedia ? 44 : 50)
            .background(isStarted ? Theme.green : (onMedia ? .white : Theme.green), in: Capsule())
        }
        .buttonStyle(.plain)
        .disabled(isStarted)
        .sensoryFeedback(.success, trigger: isStarted)
    }
}

/// Etiqueta pequeña en mayúsculas para los datos.
struct DetailLabel: View {
    let text: LocalizedStringKey

    init(_ text: LocalizedStringKey) {
        self.text = text
    }

    var body: some View {
        Text(text)
            .font(.caption.weight(.semibold))
            .textCase(.uppercase)
            .tracking(0.6)
            .foregroundStyle(DetailPalette.secondaryText)
    }
}
