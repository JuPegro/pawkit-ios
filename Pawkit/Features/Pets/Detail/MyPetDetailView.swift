import AVKit
import SwiftUI

/// Ficha de una mascota del usuario, con el mismo diseño del perfil de adopción: portada con el
/// nombre, accesos a las secciones, "de un vistazo", galería y salud. "Editar" abre el formulario.
struct MyPetDetailView: View {
    let petID: Pet.ID

    @Environment(PetStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var heroOnScreen = true
    @State private var heroEdgeColor = DetailPalette.background
    @State private var playing: PetMedia?

    private static let heroHeight: CGFloat = 440
    private static let heroDimming: Double = 0.38
    private static let heroColorTail: CGFloat = 280

    private enum Section: CaseIterable, Hashable {
        case overview, gallery, health

        var title: LocalizedStringResource {
            switch self {
            case .overview: "Overview"
            case .gallery: "Gallery"
            case .health: "Health"
            }
        }
    }

    var body: some View {
        if let pet = store.pets.first(where: { $0.id == petID }) {
            content(pet)
        } else {
            // Se eliminó desde el formulario: la ficha también se cierra.
            Color.clear.task { dismiss() }
        }
    }

    private func content(_ pet: Pet) -> some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(spacing: 14) {
                    hero(pet)
                    sectionChips(proxy)
                        .padding(.top, 4)
                        .background(alignment: .top) {
                            LinearGradient(colors: [heroEdgeColor, DetailPalette.background],
                                           startPoint: .top, endPoint: .bottom)
                                .frame(height: Self.heroColorTail)
                                .padding(.top, -14)
                                .allowsHitTesting(false)
                        }

                    VStack(spacing: 28) {
                        overview(pet).id(Section.overview)
                        gallery(pet).id(Section.gallery)
                        health(pet).id(Section.health)
                        NavigationLink(value: SettingsPage.editPet(pet.id)) {
                            Text("Edit pet")
                                .font(.headline)
                                .foregroundStyle(.white)
                                .frame(maxWidth: .infinity, minHeight: 50)
                                .background(Theme.green, in: Capsule())
                        }
                        .buttonStyle(.plain)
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
        .toolbarBackground(heroOnScreen ? .hidden : .automatic, for: .navigationBar)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.visible, for: .navigationBar)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                NavigationLink(value: SettingsPage.editPet(pet.id)) {
                    IconlyImage(.edit, size: 22)
                }
                .accessibilityLabel(Text("Edit pet"))
            }
        }
        .task(id: pet.photo) { heroEdgeColor = edgeColor(of: pet) }
        .fullScreenCover(item: $playing) { media in
            if let url = media.videoURL {
                VideoPlayer(player: AVPlayer(url: url))
                    .ignoresSafeArea()
                    .overlay(alignment: .topTrailing) {
                        Button { playing = nil } label: {
                            Image(systemName: "xmark")
                                .font(.headline)
                                .foregroundStyle(.white)
                                .frame(width: 44, height: 44)
                                .glassBackground(in: Circle())
                        }
                        .padding()
                        .accessibilityLabel(Text("Close"))
                    }
            }
        }
    }

    // MARK: - Portada

    private func hero(_ pet: Pet) -> some View {
        ZStack(alignment: .bottom) {
            Color.clear
                .overlay {
                    if let data = pet.photo, let image = UIImage(data: data) {
                        Image(uiImage: image).resizable().scaledToFill().allowsHitTesting(false)
                    } else {
                        LinearGradient(colors: [Theme.green, Theme.greenDark], startPoint: .top, endPoint: .bottom)
                    }
                }
                .frame(height: Self.heroHeight)
                .frame(maxWidth: .infinity)
                .clipped()
                .tracksOnScreen($heroOnScreen, threshold: 0.35)

            Color.black.opacity(Self.heroDimming)
            LinearGradient(stops: [
                .init(color: heroEdgeColor.opacity(0), location: 0.55),
                .init(color: heroEdgeColor, location: 1),
            ], startPoint: .top, endPoint: .bottom)

            VStack(spacing: 8) {
                Text(verbatim: pet.name)
                    .font(.system(size: 64, weight: .black, design: .rounded))
                    .tracking(-2)
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
                    .padding(.horizontal, 16)
                subtitle(pet)
                    .font(.headline)
                NavigationLink(value: SettingsPage.editPet(pet.id)) {
                    Label("Edit", systemImage: "pencil")
                        .font(.headline)
                        .foregroundStyle(.black)
                        .padding(.horizontal, 22)
                        .frame(height: 44)
                        .background(.white, in: Capsule())
                }
                .buttonStyle(.plain)
                .padding(.top, 8)
            }
            .foregroundStyle(.white)
            .shadow(color: .black.opacity(0.25), radius: 8, y: 2)
            .padding(.bottom, Self.heroHeight * 0.2 + 8)
        }
        .frame(height: Self.heroHeight)
        .clipped()
    }

    /// "Raza · edad · sexo", sin las partes que no se llenaron.
    private func subtitle(_ pet: Pet) -> Text {
        var parts: [Text] = []
        let kind = pet.breed.isEmpty ? speciesName(pet) : Text(verbatim: pet.breed)
        parts.append(kind)
        parts.append(age(pet))
        if let sex = pet.sex { parts.append(Text(sex.title)) }
        return parts.dropFirst().reduce(parts[0]) { $0 + Text(verbatim: " · ") + $1 }
    }

    private func speciesName(_ pet: Pet) -> Text {
        pet.species == .other && !pet.otherSpecies.isEmpty ? Text(verbatim: pet.otherSpecies) : Text(pet.species.title)
    }

    private func age(_ pet: Pet) -> Text {
        let months = Calendar.current.dateComponents([.month], from: pet.birthDate, to: .now).month ?? 0
        return months < 12 ? Text("\(months) months") : Text("\(months / 12) years")
    }

    private func edgeColor(of pet: Pet) -> Color {
        guard let data = pet.photo, let color = UIImage(data: data)?.averageColor(in: 0.72...0.8) else {
            return DetailPalette.background
        }
        var red: CGFloat = 0, green: CGFloat = 0, blue: CGFloat = 0, alpha: CGFloat = 0
        color.getRed(&red, green: &green, blue: &blue, alpha: &alpha)
        let keep = 1 - Self.heroDimming
        return Color(red: red * keep, green: green * keep, blue: blue * keep)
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

    // MARK: - Secciones

    private func overview(_ pet: Pet) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            DetailSectionHeader("At a glance")
            WhiteCard {
                VStack(alignment: .leading, spacing: 16) {
                    FlowLayout(spacing: 8) {
                        if let sex = pet.sex { chip(Text(sex.title)) }
                        chip(age(pet))
                        if pet.isNeutered { chip(Text("Neutered"), checked: true) }
                    }
                    HStack(spacing: 0) {
                        column(Text("Weight"), value: weightText(pet))
                        Rectangle().fill(DetailPalette.hairline).frame(width: 1, height: 36)
                        column(Text("Species"), value: speciesName(pet))
                            .padding(.leading, 16)
                    }
                    .padding(14)
                    .background(DetailPalette.fill, in: RoundedRectangle(cornerRadius: 16, style: .continuous))

                    VStack(spacing: 0) {
                        row("Born", Text(pet.birthDate, format: .dateTime.day().month(.abbreviated).year()))
                        Divider().overlay(DetailPalette.hairline)
                        row("Breed", pet.breed.isEmpty ? Text("Not set") : Text(verbatim: pet.breed))
                    }
                }
            }
        }
    }

    private func gallery(_ pet: Pet) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            DetailSectionHeader("Gallery", trailing: Text("\(pet.media.count) items"))
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 3), spacing: 10) {
                ForEach(pet.media) { item in
                    Button {
                        if item.kind == .video { playing = item }
                    } label: {
                        Color.clear
                            .aspectRatio(1, contentMode: .fit)
                            .overlay {
                                if let image = UIImage(data: item.image) {
                                    Image(uiImage: image).resizable().scaledToFill().allowsHitTesting(false)
                                }
                            }
                            .overlay {
                                if item.kind == .video {
                                    Image(systemName: "play.fill")
                                        .font(.title3)
                                        .foregroundStyle(.white)
                                        .frame(width: 40, height: 40)
                                        .background(.black.opacity(0.4), in: Circle())
                                }
                            }
                            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                            .contentShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(Text(item.kind == .video ? "Video" : "Photo"))
                }
            }
        }
    }

    private func health(_ pet: Pet) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            DetailSectionHeader("Health")
            WhiteCard {
                VStack(spacing: 0) {
                    row("Spayed or neutered", pet.isNeutered ? Text("Yes") : Text("No"))
                    Divider().overlay(DetailPalette.hairline)
                    row("Microchip", pet.microchip.isEmpty ? Text("Not set") : Text(verbatim: pet.microchip))
                    Divider().overlay(DetailPalette.hairline)
                    row("Weight", weightText(pet))
                }
            }
        }
    }

    // MARK: - Piezas

    private func weightText(_ pet: Pet) -> Text {
        guard let kilos = pet.weightKg else { return Text("Not set") }
        return Text(Measurement(value: kilos, unit: UnitMass.kilograms),
                    format: .measurement(width: .abbreviated, usage: .personWeight))
    }

    private func chip(_ text: Text, checked: Bool = false) -> some View {
        HStack(spacing: 5) {
            if checked {
                Image(systemName: "checkmark")
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(DetailPalette.positive)
            }
            text.font(.subheadline.weight(.medium))
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 7)
        .background(DetailPalette.fill, in: Capsule())
    }

    private func column(_ label: Text, value: Text) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            label
                .font(.caption)
                .foregroundStyle(DetailPalette.secondaryText)
            value
                .font(.headline)
                .lineLimit(2)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }

    private func row(_ label: LocalizedStringKey, _ value: Text) -> some View {
        HStack(alignment: .firstTextBaseline) {
            Text(label)
                .font(.subheadline)
                .foregroundStyle(DetailPalette.secondaryText)
            Spacer(minLength: 16)
            value
                .font(.subheadline.weight(.semibold))
                .multilineTextAlignment(.trailing)
        }
        .padding(.vertical, 12)
        .accessibilityElement(children: .combine)
    }
}
