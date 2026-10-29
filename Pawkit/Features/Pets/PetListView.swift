import SwiftUI

struct PetListView: View {
    @Environment(PetStore.self) private var store
    @State private var isAddingPet = false

    var body: some View {
        NavigationStack {
            Group {
                if store.pets.isEmpty {
                    ContentUnavailableView(
                        "No pets",
                        systemImage: "pawprint",
                        description: Text("Add your first pet with the + button.")
                    )
                } else {
                    List {
                        ForEach(store.pets) { pet in
                            PetRow(pet: pet)
                        }
                        .onDelete(perform: store.remove)
                    }
                }
            }
            .reservesTabBarSpace()
            .navigationTitle("Pets")
            .toolbar {
                Button("Add", systemImage: "plus") { isAddingPet = true }
            }
            .sheet(isPresented: $isAddingPet) {
                AddPetView()
            }
        }
    }
}

private struct PetRow: View {
    let pet: Pet

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: pet.species.symbol)
                .font(.title2)
                .foregroundStyle(.tint)
                .frame(width: 40)
            VStack(alignment: .leading) {
                Text(pet.name).font(.headline)
                Text("\(pet.breed) · \(Text("\(pet.age()) years"))")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
    }
}

#Preview {
    PetListView()
        .environment(PetStore.preview)
}
