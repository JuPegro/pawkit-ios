import SwiftUI

/// Segmento "My Pets": las mascotas del usuario y el botón para agregar una.
struct MyPetsSection: View {
    @Environment(PetStore.self) private var store
    let onAdd: () -> Void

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
                    PetRow(pet: pet)
                        .padding(14)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Color(.systemBackground),
                                    in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                        .contextMenu {
                            Button("Delete", systemImage: "trash", role: .destructive) {
                                withAnimation { store.remove(pet) }
                            }
                        }
                }
            }

            Button(action: onAdd) {
                Label("Add pet", systemImage: "plus")
                    .font(.headline)
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(Theme.green, in: Capsule())
            }
            .buttonStyle(.plain)
        }
    }
}

private struct PetRow: View {
    let pet: Pet

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: pet.species.symbol)
                .font(.title2)
                .foregroundStyle(Theme.green)
                .frame(width: 44, height: 44)
                .background(Theme.greenLight, in: Circle())
            VStack(alignment: .leading) {
                Text(pet.name).font(.headline)
                Text("\(pet.breed) · \(Text("\(pet.age()) years"))")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
    }
}
