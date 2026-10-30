import SwiftUI

/// Mascotas del usuario en tarjetas grandes como las del feed. El botón de agregar va abajo
/// (en la pestaña Mascotas) o en la barra de arriba (página Mis mascotas).
struct MyPetsSection: View {
    @Environment(PetStore.self) private var store
    /// Margen superior del scroll, para que cada tarjeta ocupe justo el alto visible.
    var topInset: CGFloat = 0
    var spacing: CGFloat = 28
    /// Sin acción, "Agregar mascota" abre el formulario por navegación.
    var onAdd: (() -> Void)?
    var showsAddButton = true

    var body: some View {
        VStack(spacing: spacing) {
            if store.pets.isEmpty {
                ContentUnavailableView(
                    "No pets",
                    systemImage: "pawprint",
                    description: Text("Add your first pet to keep their records in one place.")
                )
                .padding(.top, 24)
            } else {
                // Como el feed: cada tarjeta ocupa el alto visible y el scroll encaja de a una.
                LazyVStack(spacing: spacing) {
                    ForEach(store.pets) { pet in
                        NavigationLink(value: SettingsPage.petDetail(pet.id)) {
                            MyPetCard(pet: pet)
                        }
                        .buttonStyle(.plain)
                        .containerRelativeFrame(.vertical) { length, _ in length - topInset }
                        .contextMenu {
                            Button("Delete", systemImage: "trash", role: .destructive) {
                                withAnimation { store.remove(pet) }
                            }
                        }
                    }
                }
                .scrollTargetLayout()
            }

            if showsAddButton {
                if let onAdd {
                    Button(action: onAdd) { addLabel }
                        .buttonStyle(.plain)
                } else {
                    NavigationLink(value: SettingsPage.addPet) { addLabel }
                        .buttonStyle(.plain)
                }
            }
        }
    }
}

extension MyPetsSection {
    fileprivate var addLabel: some View {
        Label("Add pet", systemImage: "plus")
            .font(.headline)
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(Theme.green, in: Capsule())
    }
}

/// Tarjeta grande de una mascota, como las del feed de adopción (toma el alto que le den): la portada ocupa la tarjeta, el
/// nombre arriba y abajo un recuadro con edad, sexo y peso sobre la parte desenfocada.
struct MyPetCard: View {
    let pet: Pet

    var body: some View {
        Color.clear
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .overlay {
                Group {
                    if let data = pet.photo, let image = UIImage(data: data) {
                        Image(uiImage: image).resizable().scaledToFill()
                    } else {
                        LinearGradient(colors: [Theme.green, Theme.greenDark], startPoint: .top, endPoint: .bottom)
                            .overlay {
                                Image(systemName: pet.species.symbol)
                                    .font(.system(size: 90))
                                    .foregroundStyle(.white.opacity(0.35))
                            }
                    }
                }
                .progressiveBlur(from: 0.62, maxRadius: 28)
                .allowsHitTesting(false)
            }
            .overlay {
                LinearGradient(stops: [
                    .init(color: .black.opacity(0), location: 0.5),
                    .init(color: .black.opacity(0.55), location: 1),
                ], startPoint: .top, endPoint: .bottom)
                .allowsHitTesting(false)
            }
            .overlay(alignment: .top) { header }
            .overlay(alignment: .bottom) { stats.padding(16) }
            .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
            .cardStyle(cornerRadius: 28)
            .contentShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
            .accessibilityElement(children: .combine)
    }

    private var header: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 1) {
                Text(verbatim: pet.name)
                    .font(.system(size: 28, weight: .bold, design: .rounded))
                Group {
                    if !pet.breed.isEmpty {
                        Text(verbatim: pet.breed)
                    } else if pet.species == .other, !pet.otherSpecies.isEmpty {
                        Text(verbatim: pet.otherSpecies)
                    } else {
                        Text(pet.species.title)
                    }
                }
                .font(.subheadline.weight(.medium))
                .opacity(0.85)
            }
            Spacer(minLength: 12)
            if pet.media.count > 1 {
                Label("\(pet.media.count)", systemImage: "photo.on.rectangle")
                    .font(.caption.weight(.semibold))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(.black.opacity(0.35), in: Capsule())
            }
        }
        .foregroundStyle(.white)
        .padding(16)
        .background(LinearGradient(colors: [.black.opacity(0.35), .clear], startPoint: .top, endPoint: .bottom))
    }

    /// Recuadro con borde blanco, como en las tarjetas de adopción.
    private var stats: some View {
        HStack(spacing: 0) {
            stat("Age", value: age)
            divider
            stat("Sex", value: pet.sex.map { Text($0.title) } ?? Text(verbatim: "–"))
            divider
            stat("Weight", value: weight)
        }
        .padding(.vertical, 10)
        .foregroundStyle(.white)
        .background(.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(.white.opacity(0.7), lineWidth: 1))
    }

    private var age: Text {
        let months = Calendar.current.dateComponents([.month], from: pet.birthDate, to: .now).month ?? 0
        return months < 12 ? Text("\(months) months") : Text("\(months / 12) years")
    }

    private var weight: Text {
        guard let kilos = pet.weightKg else { return Text(verbatim: "–") }
        return Text(Measurement(value: kilos, unit: UnitMass.kilograms),
                    format: .measurement(width: .abbreviated, usage: .personWeight))
    }

    private var divider: some View {
        Rectangle().fill(.white.opacity(0.4)).frame(width: 1, height: 28)
    }

    private func stat(_ title: LocalizedStringKey, value: Text) -> some View {
        VStack(spacing: 2) {
            Text(title)
                .font(.caption)
                .opacity(0.8)
            value
                .font(.subheadline.weight(.semibold))
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity)
    }
}

/// Página "Mis mascotas": las tarjetas a pantalla completa con scroll que encaja, como el feed,
/// y el botón para agregar en la barra de arriba.
struct MyPetsPage: View {
    private static let topInset: CGFloat = 8

    var body: some View {
        ScrollView {
            MyPetsSection(topInset: Self.topInset, showsAddButton: false)
                .padding(.horizontal, 16)
        }
        .contentMargins(.top, Self.topInset, for: .scrollContent)
        .contentMargins(.bottom, 16, for: .scrollContent)
        .snapsToCards()
        .scrollIndicators(.hidden)
        .background(Color(.systemGroupedBackground))
        .navigationTitle("My Pets")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.visible, for: .navigationBar)
        // Barra sólida del color del fondo: la tarjeta que ya pasó no se ve por debajo.
        .toolbarBackground(Color(.systemGroupedBackground), for: .navigationBar)
        .toolbarBackground(.visible, for: .navigationBar)
        .modifier(HiddenTopScrollEdge())
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                NavigationLink(value: SettingsPage.addPet) {
                    Image(systemName: "plus")
                }
                .accessibilityLabel(Text("Add pet"))
            }
        }
    }
}

/// En iOS 26 el borde del scroll bajo la barra se difumina sobre el contenido; aquí se quita.
private struct HiddenTopScrollEdge: ViewModifier {
    func body(content: Content) -> some View {
        if #available(iOS 26.0, *) {
            content.scrollEdgeEffectHidden(true, for: .top)
        } else {
            content
        }
    }
}
