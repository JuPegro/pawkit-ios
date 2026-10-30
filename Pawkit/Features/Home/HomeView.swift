import SwiftUI

/// Inicio, siguiendo el diseño de referencia con los colores de Pawkit: franja con formas
/// orgánicas y las mascotas encima, próximas citas, reservar, accesos y recordatorios. Las citas
/// y recordatorios son de ejemplo (`HomeAgenda`) hasta tener datos reales.
struct HomeView: View {
    @Environment(PetStore.self) private var store
    @State private var path = NavigationPath()
    @AppStorage(UserProfile.nameKey) private var fullName = ""

    private static let headerFadeHeight: CGFloat = 14

    /// Etiqueta de cada mascota: verde claro y menta, alternados.
    private static let tagStyles: [(fill: Color, text: Color)] = [
        (Theme.greenLight, Theme.greenDark),
        (Color(red: 0.86, green: 0.95, blue: 0.93), Color(red: 0.05, green: 0.45, blue: 0.42)),
    ]

    var body: some View {
        NavigationStack(path: $path) {
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    greeting
                        .padding(.bottom, 16)
                    petsBanner
                        .padding(.bottom, 20)
                    visits
                        .padding(.bottom, 24)
                    bookCard
                        .padding(.bottom, 10)
                    quickActions
                        .padding(.bottom, 32)
                    reminders
                }
                .padding(.horizontal, 16)
                .padding(.top, Self.headerFadeHeight)
                .padding(.bottom, 16)
            }
            .scrollIndicators(.hidden)
            .background { BrandBackdrop().ignoresSafeArea() }
            // Encabezado fijo, como en Tienda y Mascotas: el contenido pasa por debajo.
            .safeAreaInset(edge: .top, spacing: 0) {
                header
                    .padding(.horizontal, 16)
                    .padding(.top, 4)
                    .padding(.bottom, 4)
                    .background {
                        BrandBackdrop()
                            .mask {
                                VStack(spacing: 0) {
                                    Color.black
                                    LinearGradient(colors: [.black, .clear], startPoint: .top, endPoint: .bottom)
                                        .frame(height: Self.headerFadeHeight)
                                }
                            }
                            .padding(.bottom, -Self.headerFadeHeight)
                            .ignoresSafeArea(edges: .top)
                    }
            }
            .reservesTabBarSpace()
            .toolbar(.hidden, for: .navigationBar)
            .tabBarRoot(pushed: !path.isEmpty)
            .navigationDestination(for: SettingsPage.self) { $0.destination }
        }
    }

    private func tagStyle(for name: String) -> (fill: Color, text: Color) {
        let index = store.pets.firstIndex { $0.name == name } ?? (name == HomeAgenda.fallbackNames.1 ? 1 : 0)
        return Self.tagStyles[index % Self.tagStyles.count]
    }

    // MARK: - Encabezado

    /// El mismo de la Tienda y Mascotas: avatar (abre el Perfil), logo y notificaciones.
    private var header: some View {
        HStack {
            Button { path.append(SettingsPage.profile) } label: { UserAvatar(size: 38) }
                .buttonStyle(.plain)
            Spacer()
            PawkitLogo(size: 30, dotColor: .white, showsMark: false,
                       outline: AnyShapeStyle(LinearGradient(colors: [Theme.green, Theme.greenDark],
                                                             startPoint: .top, endPoint: .bottom)))
            Spacer()
            IconlyImage(.notification, style: .bold, size: 20)
                .foregroundStyle(.primary)
                .frame(width: 38, height: 38)
                .background(Color(.systemBackground))
                .cardStyle(in: Circle(), border: .white, borderWidth: 1.5)
                .accessibilityLabel(Text("Notifications"))
        }
    }

    /// "Hola, Juan" con el primer nombre del perfil y una línea debajo.
    private var greeting: some View {
        let firstName = UserProfile.splitName(fullName).first
        return VStack(alignment: .leading, spacing: 2) {
            Group {
                if firstName.isEmpty { Text("Hi") } else { Text("Hi, \(firstName)") }
            }
            .font(.title3.weight(.semibold))
            Text("Everything your pets need")
                .font(.subheadline)
                .opacity(0.9)
        }
        // Verde oscuro de la marca (el del borde del logo): se lee bien sobre el degradado.
        .foregroundStyle(Theme.greenDark)
    }

    // MARK: - Mascotas

    private static let bannerHeight: CGFloat = 92
    private static let avatarSize: CGFloat = 90

    /// Franja verde con formas orgánicas; las mascotas quedan a medio salir por abajo.
    private var petsBanner: some View {
        ZStack(alignment: .bottom) {
            OrganicBanner()
                .frame(height: Self.bannerHeight)
                .clipShape(RoundedRectangle(cornerRadius: 30, style: .continuous))
                .frame(maxHeight: .infinity, alignment: .top)

            HStack(spacing: 20) {
                if store.pets.isEmpty {
                    NavigationLink(value: SettingsPage.addPet) {
                        Image(systemName: "plus")
                            .font(.title2.weight(.semibold))
                            .foregroundStyle(Theme.green)
                            .frame(width: Self.avatarSize, height: Self.avatarSize)
                            .background(Theme.greenLight, in: Circle())
                            .overlay(Circle().strokeBorder(.white, lineWidth: 4))
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(Text("Add pet"))
                }
                ForEach(Array(store.pets.prefix(3).enumerated()), id: \.element.id) { index, pet in
                    NavigationLink(value: SettingsPage.petDetail(pet.id)) {
                        PetAvatar(pet: pet, size: Self.avatarSize)
                            .background(Self.tagStyles[index % 2].text, in: Circle())
                            .overlay(Circle().strokeBorder(.white, lineWidth: 4))
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(Text(verbatim: pet.name))
                }
            }
            .frame(maxWidth: .infinity)
        }
        .frame(height: Self.bannerHeight + Self.avatarSize * 0.55)
    }

    // MARK: - Citas

    private var visits: some View {
        let items = HomeAgenda.visits(for: store.pets)
        return VStack(spacing: 22) {
            ForEach(items) { visit in
                HStack(spacing: 16) {
                    visitImage(visit)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(visit.title)
                            .font(.body.weight(.semibold))
                            .lineLimit(1)
                        Text(verbatim: visit.vet)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    Spacer(minLength: 8)
                    VStack(alignment: .trailing, spacing: 8) {
                        Text(visit.date, format: .dateTime.month(.abbreviated).day())
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                        let style = tagStyle(for: visit.petName)
                        Text(verbatim: visit.petName)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(style.text)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 5)
                            .background(style.fill, in: Capsule())
                    }
                }
            }
        }
    }

    /// La foto de la mascota de la cita; sin foto, el ícono del tipo de visita.
    @ViewBuilder private func visitImage(_ visit: UpcomingVisit) -> some View {
        if let pet = store.pets.first(where: { $0.name == visit.petName }), pet.photo != nil {
            PetAvatar(pet: pet, size: 64)
                .overlay(Circle().strokeBorder(.white, lineWidth: 2))
                .cardStyle(in: Circle(), border: .clear)
        } else {
            Image(systemName: visit.symbol)
                .font(.system(size: 22, weight: .medium))
                .foregroundStyle(Theme.green)
                .frame(width: 64, height: 64)
                .background(Theme.greenLight, in: Circle())
        }
    }

    // MARK: - Reservar y accesos

    private var bookCard: some View {
        Button {} label: {
            VStack(alignment: .leading, spacing: 4) {
                Text("Book an appointment")
                    .font(.title3.weight(.semibold))
                Text("Schedule a new visit for your pet.")
                    .font(.subheadline)
                    .opacity(0.8)
            }
            // Deja libre la esquina del perro y el gato.
            .padding(.trailing, 96)
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 18)
            .frame(height: 92)
            .background(alignment: .bottomTrailing) {
                // Perro y gato asomándose a la derecha, como en la ilustración de referencia.
                HStack(alignment: .bottom, spacing: -4) {
                    Image(systemName: "cat.fill")
                        .font(.system(size: 32))
                        .foregroundStyle(Theme.greenLight.opacity(0.9))
                    Image(systemName: "dog.fill")
                        .font(.system(size: 54))
                        .foregroundStyle(.white.opacity(0.9))
                }
                .offset(x: -8, y: 6)
            }
            .background(LinearGradient(colors: [Theme.green, Theme.greenDark], startPoint: .leading, endPoint: .trailing))
            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
            .cardStyle(cornerRadius: 22)
        }
        .buttonStyle(.plain)
    }

    private var quickActions: some View {
        HStack(spacing: 10) {
            NavigationLink(value: store.pets.isEmpty ? SettingsPage.addPet : SettingsPage.myPets) {
                quickTile("Health records", symbol: "flask")
            }
            .buttonStyle(.plain)
            Button {} label: { quickTile("Message a vet", symbol: "calendar.badge.clock") }
                .buttonStyle(.plain)
        }
    }

    private func quickTile(_ title: LocalizedStringKey, symbol: String) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Image(systemName: symbol)
                .font(.system(size: 22, weight: .regular))
                .foregroundStyle(.primary)
            Spacer(minLength: 16)
            Text(title)
                .font(.body.weight(.semibold))
                .foregroundStyle(.primary)
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .frame(height: 116)
        .background(Color(.systemBackground))
        .cardStyle(cornerRadius: 22)
        .contentShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    // MARK: - Recordatorios

    private var reminders: some View {
        VStack(alignment: .leading, spacing: 22) {
            HStack {
                Text("Reminders")
                    .font(.title3.weight(.semibold))
                Spacer()
                Button {} label: {
                    HStack(spacing: 6) {
                        Text("See all")
                        Image(systemName: "chevron.right").font(.subheadline.weight(.semibold))
                    }
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(.primary)
                }
                .buttonStyle(.plain)
            }
            ForEach(HomeAgenda.reminders(for: store.pets)) { reminder in
                HStack(spacing: 16) {
                    Image(systemName: reminder.symbol)
                        .font(.system(size: 20, weight: .regular))
                        .foregroundStyle(.primary)
                        .frame(width: 64, height: 64)
                        .background(Color.black.opacity(0.05), in: Circle())
                    VStack(alignment: .leading, spacing: 4) {
                        Text(reminder.title)
                            .font(.body.weight(.semibold))
                        Text("\(Text(verbatim: reminder.petName)) · Due \(Text(reminder.due, format: .dateTime.month(.abbreviated).day()))")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.subheadline.weight(.semibold))
                }
            }
        }
    }
}

/// Franja con manchas orgánicas en dos verdes, como la de la referencia.
private struct OrganicBanner: View {
    var body: some View {
        GeometryReader { proxy in
            let w = proxy.size.width, h = proxy.size.height
            ZStack {
                Theme.greenDark
                Group {
                    blob(width: 0.36 * w, height: 0.9 * h, x: 0.08 * w, y: 0.25 * h, angle: -24)
                    blob(width: 0.22 * w, height: 1.1 * h, x: 0.36 * w, y: 0.7 * h, angle: 35)
                    blob(width: 0.3 * w, height: 0.7 * h, x: 0.6 * w, y: 0.1 * h, angle: 12)
                    blob(width: 0.26 * w, height: 1.0 * h, x: 0.9 * w, y: 0.75 * h, angle: -30)
                    blob(width: 0.14 * w, height: 0.5 * h, x: 0.75 * w, y: 0.55 * h, angle: 60)
                }
                // Más claras que el fondo, como las manchas amarillas sobre naranja de la referencia.
                .foregroundStyle(Color(red: 0.36, green: 0.78, blue: 0.52))
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func blob(width: CGFloat, height: CGFloat, x: CGFloat, y: CGFloat, angle: Double) -> some View {
        Capsule()
            .frame(width: width, height: height)
            .rotationEffect(.degrees(angle))
            .position(x: x, y: y)
    }
}

#Preview {
    HomeView()
        .environment(PetStore.preview)
        .environment(CartStore())
        .environment(RecentlyViewedStore())
}
