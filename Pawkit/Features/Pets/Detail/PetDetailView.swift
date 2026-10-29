import SwiftUI

/// Colores del perfil: fondo claro y tarjetas con tonos suaves tomados de las fotos.
enum DetailPalette {
    static let background = Color(.systemGroupedBackground)
    static let olive = Color(red: 0.93, green: 0.95, blue: 0.91)
    static let bark = Color(red: 0.98, green: 0.95, blue: 0.91)
    static let pine = Color(red: 0.92, green: 0.96, blue: 0.95)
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

    @State private var isSaved = false
    @State private var applicationStarted = false
    @State private var heroOnScreen = true

    private static let heroHeight: CGFloat = 400

    @Environment(\.isTabActive) private var isTabActive
    @Environment(\.scenePhase) private var scenePhase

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

                    Group {
                        OverviewSection(pet: pet, profile: profile)
                            .id(Section.overview)
                        GallerySection(profile: profile)
                            .id(Section.gallery)
                        HealthSection(profile: profile)
                            .id(Section.health)
                        WeightSection(profile: profile)
                        PersonalitySection(profile: profile)
                            .id(Section.personality)
                        CareSection(profile: profile)
                        AdoptionSection(pet: pet, profile: profile, applicationStarted: $applicationStarted)
                            .id(Section.adoption)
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

        // Sobre el video: barra transparente con hora y botones en blanco. Al pasar el
        // contenido claro por debajo, vuelve la barra normal con su desenfoque.
        .toolbarBackground(heroOnScreen ? .hidden : .automatic, for: .navigationBar)
        .toolbarColorScheme(heroOnScreen ? .dark : nil, for: .navigationBar)
        .animation(.easeInOut(duration: 0.2), value: heroOnScreen)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    withAnimation(.snappy) { isSaved.toggle() }
                } label: {
                    IconlyImage(.heart, style: isSaved ? .bold : .light, size: 22)
                        .foregroundStyle(isSaved ? .pink : (heroOnScreen ? .white : .primary))
                }
                .accessibilityLabel(Text(isSaved ? "Saved" : "Save"))
                .sensoryFeedback(.selection, trigger: isSaved)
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
                    Image(photo).resizable().scaledToFill()
                }
            }
            .frame(height: Self.heroHeight)
            .frame(maxWidth: .infinity)
            .clipped()
            .tracksOnScreen($heroOnScreen, threshold: 0.35)

            LinearGradient(stops: [
                .init(color: .black.opacity(0.4), location: 0),
                .init(color: .clear, location: 0.3),
                .init(color: .black.opacity(0.65), location: 1),
            ], startPoint: .top, endPoint: .bottom)

            VStack(spacing: 8) {
                Text(verbatim: pet.name)
                    .font(.system(size: 64, weight: .black, design: .rounded))
                    .tracking(-2)
                Text("\(Text(pet.breed)) · \(Text("\(pet.ageInYears) years")) · \(Text(pet.sex.title))")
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
                    .padding(.top, 6)
            }
            .foregroundStyle(.white)
            .padding(.bottom, 24)
        }
        .frame(height: Self.heroHeight)
        .clipShape(UnevenRoundedRectangle(bottomLeadingRadius: 32, bottomTrailingRadius: 32, style: .continuous))
    }

    private func sectionChips(_ proxy: ScrollViewProxy) -> some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(Section.allCases, id: \.self) { section in
                    Button {
                        withAnimation(.snappy) { proxy.scrollTo(section, anchor: .top) }
                    } label: {
                        Text(section.title)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.primary)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 10)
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
            .padding(.horizontal, 26)
            .frame(maxWidth: fullWidth ? .infinity : nil)
            .frame(height: 50)
            .background(isStarted ? Theme.green : (onMedia ? .white : Theme.green), in: Capsule())
        }
        .buttonStyle(.plain)
        .disabled(isStarted)
        .sensoryFeedback(.success, trigger: isStarted)
    }
}

/// Tarjeta de sección del perfil.
struct DetailCard<Content: View>: View {
    let title: LocalizedStringKey
    var subtitle: Text?
    var tint: Color = DetailPalette.surface
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.title2.weight(.bold))
                if let subtitle {
                    subtitle
                        .font(.subheadline)
                        .foregroundStyle(DetailPalette.secondaryText)
                }
            }
            content
        }
        .foregroundStyle(.primary)
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(tint)
        .cardStyle(cornerRadius: 28)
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
