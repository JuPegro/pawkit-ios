import SwiftUI

/// Segmento "My Pets": las mascotas del usuario y el botón para agregar una.
struct MyPetsSection: View {
    @Environment(PetStore.self) private var store
    /// Sin acción, "Agregar mascota" abre el formulario por navegación.
    var onAdd: (() -> Void)?

    var body: some View {
        VStack(spacing: 12) {
            if store.pets.isEmpty {
                ContentUnavailableView(
                    "No pets",
                    systemImage: "pawprint",
                    description: Text("Add your first pet to keep their records in one place.")
                )
                .padding(.top, 24)
            } else {
                ForEach(store.pets) { pet in
                    NavigationLink(value: SettingsPage.petDetail(pet.id)) {
                        HStack {
                            PetRow(pet: pet)
                            Spacer()
                            Image(systemName: "chevron.right")
                                .font(.caption.weight(.bold))
                                .foregroundStyle(.primary)
                        }
                        .padding(14)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Color(.systemBackground))
                        .cardStyle(cornerRadius: 20)
                        .contentShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                    }
                    .buttonStyle(.plain)
                        .contextMenu {
                            Button("Delete", systemImage: "trash", role: .destructive) {
                                withAnimation { store.remove(pet) }
                            }
                        }
                }
            }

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

private struct PetRow: View {
    let pet: Pet

    var body: some View {
        HStack(spacing: 12) {
            PetAvatar(pet: pet)
            VStack(alignment: .leading) {
                Text(pet.name).font(.headline)
                Text("\(pet.breed) · \(Text("\(pet.age()) years"))")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
    }
}
