import PhotosUI
import SwiftUI

/// Inicio, siguiendo el diseño de referencia con los colores de Pawkit: franja con formas
/// orgánicas y las mascotas encima, próximas citas, reservar, accesos y recordatorios. Las citas
/// y recordatorios son de ejemplo (`HomeAgenda`) hasta tener datos reales.
struct HomeView: View {
    @Environment(PetStore.self) private var store
    @State private var path = NavigationPath()
    @AppStorage(UserProfile.nameKey) private var fullName = ""

    private static let headerFadeHeight: CGFloat = 14
    /// Foto de portada del Inicio (de cada cuenta); sin foto, el patrón verde.
    @AppStorage("homeCoverPhoto") private var coverPhoto: Data?
    @AppStorage(HomeCoverOption.storageKey) private var coverDesign = ""
    @State private var picksCover = false
    #if DEBUG
    @State private var showsCoverDesigns = ProcessInfo.processInfo.arguments.contains("--preview-home-covers")
    #else
    @State private var showsCoverDesigns = false
    #endif
    @State private var coverItem: PhotosPickerItem?

    private var selectedCover: HomeCoverOption {
        HomeCoverOption.resolve(savedValue: coverDesign, hasPhoto: coverPhoto != nil)
    }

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

    private static let bannerHeight: CGFloat = 120
    private static let avatarSize: CGFloat = 96

    /// Portada: el patrón verde (o la foto que elija el usuario) con la cámara para cambiarla, y
    /// las mascotas a medio salir por abajo con su nombre.
    private var petsBanner: some View {
        VStack(spacing: 8) {
            ZStack(alignment: .bottom) {
                cover
                    .frame(height: Self.bannerHeight)
                    .clipShape(RoundedRectangle(cornerRadius: 30, style: .continuous))
                    .overlay(alignment: .topLeading) { coverButton.padding(12) }
                    .frame(maxHeight: .infinity, alignment: .top)

                HStack(spacing: 22) {
                    if store.pets.isEmpty {
                        NavigationLink(value: SettingsPage.addPet) {
                            Image(systemName: "plus")
                                .font(.title.weight(.semibold))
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
            .frame(height: Self.bannerHeight + Self.avatarSize * 0.5)

            // Nombres debajo de cada círculo.
            HStack(spacing: 22) {
                if store.pets.isEmpty {
                    name(Text("Add pet"))
                }
                ForEach(store.pets.prefix(3)) { pet in
                    name(Text(verbatim: pet.name))
                }
            }
            .frame(maxWidth: .infinity)
        }
        .photosPicker(isPresented: $picksCover, selection: $coverItem, matching: .images)
        .onChange(of: coverItem) { loadCover() }
        .sheet(isPresented: $showsCoverDesigns) {
            HomeCoverPicker(selected: selectedCover, onSelect: selectCover)
        }
    }

    private func name(_ text: Text) -> some View {
        text
            .font(.system(size: 20, weight: .bold, design: .rounded))
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            .frame(width: Self.avatarSize)
    }

    @ViewBuilder private var cover: some View {
        if let asset = selectedCover.assetName {
            Color.clear.overlay { Image(decorative: asset).resizable().scaledToFill().allowsHitTesting(false) }
        } else if selectedCover == .photo, let coverPhoto, let image = UIImage(data: coverPhoto) {
            Color.clear.overlay { Image(uiImage: image).resizable().scaledToFill().allowsHitTesting(false) }
        } else {
            OrganicBanner()
        }
    }

    /// Cámara en vidrio para cambiar la portada; con foto, también se puede volver al patrón.
    private var coverButton: some View {
        Menu {
            Button("Cover designs", systemImage: "paintpalette") { showsCoverDesigns = true }
            Button("Choose cover photo", systemImage: "photo.on.rectangle") { picksCover = true }
            if selectedCover != .original {
                Button("Use original pattern", systemImage: "arrow.counterclockwise") { selectCover(.original) }
            }
            if coverPhoto != nil && selectedCover != .photo {
                Button("Use saved cover photo", systemImage: "photo") { selectCover(.photo) }
            }
            if coverPhoto != nil && selectedCover == .photo {
                Button("Remove cover photo", systemImage: "trash", role: .destructive) {
                    withAnimation(.snappy) {
                        coverPhoto = nil
                        coverDesign = HomeCoverOption.original.rawValue
                    }
                }
            }
        } label: {
            IconlyImage(.camera, size: 20)
                .foregroundStyle(.white)
                .frame(width: 44, height: 44)
                .background(.black.opacity(0.18), in: Circle())
                .glassBackground(in: Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text("Change cover"))
    }

    private func loadCover() {
        guard let coverItem else { return }
        Task {
            guard let data = try? await coverItem.loadTransferable(type: Data.self),
                  let jpeg = UIImage(data: data)?.downscaledJPEG(maxSide: 900),
                  self.coverItem == coverItem else { return }
            withAnimation(.snappy) {
                coverPhoto = jpeg
                coverDesign = HomeCoverOption.photo.rawValue
            }
            self.coverItem = nil
        }
    }

    private func selectCover(_ option: HomeCoverOption) {
        // Invalidate an older photo import without deleting the user's saved photo.
        coverItem = nil
        withAnimation(.snappy) { coverDesign = option.rawValue }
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

/// Patrón de curvas orgánicas en dos verdes, como el de la referencia: trazos gruesos y
/// redondeados que serpentean y se cruzan.
private struct OrganicBanner: View {
    private static let light = Color(red: 0.36, green: 0.78, blue: 0.52)

    /// Cada curva en coordenadas relativas (0…1): inicio, y pares de control/destino.
    private static let squiggles: [[CGPoint]] = [
        [.init(x: -0.05, y: 0.2), .init(x: 0.1, y: -0.1), .init(x: 0.18, y: 0.3), .init(x: 0.26, y: 0.7),
         .init(x: 0.12, y: 0.85), .init(x: 0.02, y: 1.0), .init(x: 0.1, y: 1.2)],
        [.init(x: 0.3, y: -0.15), .init(x: 0.42, y: 0.2), .init(x: 0.32, y: 0.45), .init(x: 0.22, y: 0.7),
         .init(x: 0.38, y: 0.8), .init(x: 0.52, y: 0.9), .init(x: 0.46, y: 1.2)],
        [.init(x: 0.5, y: -0.1), .init(x: 0.62, y: 0.05), .init(x: 0.58, y: 0.35), .init(x: 0.54, y: 0.6),
         .init(x: 0.7, y: 0.62), .init(x: 0.84, y: 0.64), .init(x: 0.8, y: 0.95)],
        [.init(x: 0.72, y: -0.15), .init(x: 0.86, y: 0.15), .init(x: 0.98, y: 0.1), .init(x: 1.1, y: 0.05),
         .init(x: 1.0, y: 0.4), .init(x: 0.9, y: 0.75), .init(x: 1.05, y: 1.1)],
        [.init(x: 0.6, y: 1.15), .init(x: 0.62, y: 0.9), .init(x: 0.72, y: 0.85), .init(x: 0.8, y: 0.8),
         .init(x: 0.9, y: 1.0), .init(x: 0.95, y: 1.1), .init(x: 0.98, y: 1.2)],
        [.init(x: 0.12, y: 0.45), .init(x: 0.2, y: 0.55), .init(x: 0.3, y: 0.15), .init(x: 0.36, y: -0.05),
         .init(x: 0.24, y: -0.1), .init(x: 0.16, y: -0.12), .init(x: 0.2, y: -0.3)],
    ]

    var body: some View {
        Canvas { context, size in
            context.fill(Path(CGRect(origin: .zero, size: size)), with: .color(Theme.green))
            let width = size.height * 0.24
            for points in Self.squiggles {
                let p = points.map { CGPoint(x: $0.x * size.width, y: $0.y * size.height) }
                var path = Path()
                path.move(to: p[0])
                path.addQuadCurve(to: p[2], control: p[1])
                path.addQuadCurve(to: p[4], control: p[3])
                path.addQuadCurve(to: p[6], control: p[5])
                context.stroke(path, with: .color(Self.light),
                               style: StrokeStyle(lineWidth: width, lineCap: .round, lineJoin: .round))
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

#Preview {
    HomeView()
        .environment(PetStore.preview)
        .environment(CartStore())
        .environment(RecentlyViewedStore())
}
