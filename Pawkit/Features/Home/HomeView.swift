import SwiftUI

/// Inicio: tus mascotas en una franja verde, las próximas citas, reservar, accesos rápidos y los
/// recordatorios de salud. Por ahora las citas y recordatorios son de ejemplo (`HomeAgenda`).
struct HomeView: View {
    @Environment(PetStore.self) private var store
    /// Ruta de navegación: el avatar empuja el Perfil y, desde él, sus páginas.
    @State private var path = NavigationPath()

    var body: some View {
        NavigationStack(path: $path) {
            ScrollView {
                VStack(spacing: 18) {
                    header
                    petsBanner
                    visits
                    bookCard
                    quickActions
                    reminders
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 16)
            }
            .scrollIndicators(.hidden)
            .background { BrandBackdrop().ignoresSafeArea() }
            .reservesTabBarSpace()
            .toolbar(.hidden, for: .navigationBar)
            .tabBarRoot(pushed: !path.isEmpty)
            .navigationDestination(for: SettingsPage.self) { $0.destination }
        }
    }

    // MARK: - Encabezado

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
        .padding(.top, 4)
    }

    // MARK: - Mascotas

    private static let bannerHeight: CGFloat = 96
    private static let avatarSize: CGFloat = 76

    /// Franja verde con huellas y las mascotas encima, a medio salir de la franja.
    private var petsBanner: some View {
        ZStack(alignment: .bottom) {
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .fill(LinearGradient(colors: [Theme.green, Theme.greenDark],
                                     startPoint: .topLeading, endPoint: .bottomTrailing))
                .overlay {
                    // Huellas sueltas de fondo.
                    ZStack {
                        ForEach(Self.pawSpots.indices, id: \.self) { index in
                            let spot = Self.pawSpots[index]
                            IconlyImage(.paw, style: .bold, size: spot.size)
                                .foregroundStyle(.white.opacity(0.12))
                                .rotationEffect(.degrees(spot.angle))
                                .offset(x: spot.x, y: spot.y)
                        }
                    }
                }
                .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
                .frame(height: Self.bannerHeight)
                .frame(maxHeight: .infinity, alignment: .top)

            HStack(spacing: -10) {
                ForEach(store.pets.prefix(4)) { pet in
                    NavigationLink(value: SettingsPage.petDetail(pet.id)) {
                        PetAvatar(pet: pet, size: Self.avatarSize)
                            .overlay(Circle().strokeBorder(.white, lineWidth: 4))
                            .cardStyle(in: Circle(), border: .clear)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(Text(verbatim: pet.name))
                }
                NavigationLink(value: SettingsPage.addPet) {
                    Image(systemName: "plus")
                        .font(.title2.weight(.semibold))
                        .foregroundStyle(Theme.green)
                        .frame(width: Self.avatarSize, height: Self.avatarSize)
                        .background(Theme.greenLight, in: Circle())
                        .overlay(Circle().strokeBorder(.white, lineWidth: 4))
                        .cardStyle(in: Circle(), border: .clear)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Text("Add pet"))
            }
        }
        .frame(height: Self.bannerHeight + Self.avatarSize / 2)
    }

    private struct PawSpot {
        let x: CGFloat, y: CGFloat, size: CGFloat, angle: Double
    }

    private static let pawSpots = [
        PawSpot(x: -140, y: -18, size: 34, angle: -20), PawSpot(x: -70, y: 22, size: 22, angle: 15),
        PawSpot(x: 10, y: -26, size: 28, angle: 30), PawSpot(x: 90, y: 16, size: 36, angle: -10),
        PawSpot(x: 150, y: -22, size: 24, angle: 25),
    ]

    // MARK: - Citas

    private var visits: some View {
        let items = HomeAgenda.visits(for: store.pets)
        return VStack(spacing: 0) {
            ForEach(items.indices, id: \.self) { index in
                let visit = items[index]
                if index > 0 { SettingsDivider() }
                HStack(spacing: 12) {
                    Image(systemName: visit.symbol)
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(Theme.green)
                        .frame(width: 44, height: 44)
                        .background(Theme.greenLight, in: Circle())
                    VStack(alignment: .leading, spacing: 2) {
                        Text(visit.title)
                            .font(.subheadline.weight(.semibold))
                        Text(verbatim: visit.vet)
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                    Spacer(minLength: 8)
                    VStack(alignment: .trailing, spacing: 4) {
                        Text(visit.date, format: .dateTime.month(.abbreviated).day())
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                        petTag(visit.petName)
                    }
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 12)
            }
        }
        .background(Color(.systemBackground))
        .cardStyle(cornerRadius: 20)
    }

    private func petTag(_ name: String) -> some View {
        Text(verbatim: name)
            .font(.caption.weight(.semibold))
            .foregroundStyle(Theme.greenDark)
            .padding(.horizontal, 10)
            .padding(.vertical, 4)
            .background(Theme.greenLight, in: Capsule())
    }

    // MARK: - Reservar y accesos

    private var bookCard: some View {
        Button {} label: {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Book an appointment")
                        .font(.headline)
                    Text("Schedule a new visit for your pet.")
                        .font(.footnote)
                        .opacity(0.85)
                }
                Spacer(minLength: 8)
                IconlyImage(.calendar, style: .bold, size: 22)
                    .frame(width: 46, height: 46)
                    .background(.white.opacity(0.2), in: Circle())
            }
            .foregroundStyle(.white)
            .padding(16)
            .background {
                LinearGradient(colors: [Theme.green, Theme.greenDark], startPoint: .leading, endPoint: .trailing)
                    .overlay(alignment: .bottomTrailing) {
                        IconlyImage(.paw, style: .bold, size: 54)
                            .foregroundStyle(.white.opacity(0.1))
                            .rotationEffect(.degrees(-18))
                            .offset(x: -64, y: 8)
                    }
            }
            .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
            .cardStyle(cornerRadius: 20)
        }
        .buttonStyle(.plain)
    }

    private var quickActions: some View {
        HStack(spacing: 12) {
            NavigationLink(value: store.pets.isEmpty ? SettingsPage.addPet : SettingsPage.myPets) {
                quickTile("Health records", symbol: "cross.case")
            }
            .buttonStyle(.plain)
            Button {} label: { quickTile("Message a vet", icon: .chat) }
                .buttonStyle(.plain)
        }
    }

    private func quickTile(_ title: LocalizedStringKey, symbol: String? = nil, icon: Iconly? = nil) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            Group {
                if let icon {
                    IconlyImage(icon, size: 24)
                } else if let symbol {
                    Image(systemName: symbol).font(.system(size: 20))
                }
            }
            .foregroundStyle(Theme.green)
            Text(title)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.primary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(Color(.systemBackground))
        .cardStyle(cornerRadius: 20)
        .contentShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    // MARK: - Recordatorios

    private var reminders: some View {
        let items = HomeAgenda.reminders(for: store.pets)
        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Reminders")
                    .font(.headline)
                Spacer()
                Button {} label: {
                    HStack(spacing: 4) {
                        Text("See all")
                        Image(systemName: "chevron.right").font(.caption.weight(.bold))
                    }
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(.primary)
                }
                .buttonStyle(.plain)
            }
            .padding(.top, 6)
            VStack(spacing: 0) {
                ForEach(items.indices, id: \.self) { index in
                    let reminder = items[index]
                    if index > 0 { SettingsDivider() }
                    HStack(spacing: 12) {
                        Image(systemName: reminder.symbol)
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(.primary)
                            .frame(width: 44, height: 44)
                            .background(Color(.secondarySystemFill), in: Circle())
                        VStack(alignment: .leading, spacing: 2) {
                            Text(reminder.title)
                                .font(.subheadline.weight(.semibold))
                            Text("\(Text(verbatim: reminder.petName)) · Due \(Text(reminder.due, format: .dateTime.month(.abbreviated).day()))")
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.caption.weight(.bold))
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 12)
                }
            }
            .background(Color(.systemBackground))
            .cardStyle(cornerRadius: 20)
        }
    }
}

#Preview {
    HomeView()
        .environment(PetStore.preview)
        .environment(CartStore())
        .environment(RecentlyViewedStore())
}
