import SwiftUI

/// Colores del perfil: fondo casi negro y tarjetas con tonos tomados de las fotos.
enum DetailPalette {
    static let background = Color(red: 0.06, green: 0.07, blue: 0.055)
    static let olive = Color(red: 0.22, green: 0.27, blue: 0.20)
    static let bark = Color(red: 0.26, green: 0.19, blue: 0.14)
    static let pine = Color(red: 0.13, green: 0.19, blue: 0.18)
    static let surface = Color.white.opacity(0.06)
    static let gold = Color(red: 0.90, green: 0.66, blue: 0.36)
    static let positive = Color(red: 0.50, green: 0.82, blue: 0.55)
    static let warning = Color(red: 0.97, green: 0.76, blue: 0.35)
    static let negative = Color(red: 0.96, green: 0.48, blue: 0.42)
    static let secondaryText = Color.white.opacity(0.62)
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
            .overlay(alignment: .top) {
                // Lo que pasa por debajo de la hora y los botones se funde con el fondo.
                EdgeFade(edge: .top, color: DetailPalette.background)
                    .frame(height: 70)
                    .ignoresSafeArea(edges: .top)
            }
            .reservesTabBarSpace()
        }
        .preference(key: TabBarFadeColorKey.self, value: isTabActive ? DetailPalette.background : nil)
        .environment(\.colorScheme, .dark)
        .toolbarBackground(.hidden, for: .navigationBar)
        .toolbarColorScheme(.dark, for: .navigationBar)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    withAnimation(.snappy) { isSaved.toggle() }
                } label: {
                    IconlyImage(.heart, style: isSaved ? .bold : .light, size: 22)
                        .foregroundStyle(isSaved ? .pink : .white)
                }
                .accessibilityLabel(Text(isSaved ? "Saved" : "Save"))
                .sensoryFeedback(.selection, trigger: isSaved)
            }
        }
    }

    // MARK: - Hero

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
            .frame(height: 580)
            .frame(maxWidth: .infinity)
            .clipped()
            .tracksOnScreen($heroOnScreen, threshold: 0.2)

            LinearGradient(stops: [
                .init(color: .black.opacity(0.45), location: 0),
                .init(color: .clear, location: 0.25),
                .init(color: DetailPalette.background.opacity(0.7), location: 0.7),
                .init(color: DetailPalette.background, location: 1),
            ], startPoint: .top, endPoint: .bottom)

            VStack(spacing: 10) {
                Text(verbatim: pet.name)
                    .font(.system(size: 76, weight: .black, design: .rounded))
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
                .foregroundStyle(DetailPalette.secondaryText)

                StartAdoptionButton(isStarted: $applicationStarted)
                    .padding(.top, 8)
            }
            .foregroundStyle(.white)
            .padding(.bottom, 28)
        }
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
                            .foregroundStyle(.white)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 10)
                            .background(DetailPalette.surface, in: Capsule())
                            .overlay(Capsule().strokeBorder(.white.opacity(0.12)))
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
            .foregroundStyle(isStarted ? .white : .black)
            .padding(.horizontal, 26)
            .frame(maxWidth: fullWidth ? .infinity : nil)
            .frame(height: 50)
            .background(isStarted ? Theme.green : .white, in: Capsule())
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
        .foregroundStyle(.white)
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(tint, in: RoundedRectangle(cornerRadius: 28, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 28, style: .continuous).strokeBorder(.white.opacity(0.06)))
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
