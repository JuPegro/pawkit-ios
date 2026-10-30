import SwiftUI

struct AddPetView: View {
    @Environment(PetStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    @State private var name = ""
    @State private var species: Species = .dog
    @State private var breed = ""
    @State private var birthDate = Date.now

    private var canSave: Bool {
        !name.trimmingCharacters(in: .whitespaces).isEmpty
    }

    var body: some View {
        NavigationStack {
            Form {
                TextField("Name", text: $name)
                Picker("Species", selection: $species) {
                    ForEach(Species.allCases) { Text($0.title).tag($0) }
                }
                TextField("Breed", text: $breed)
                DatePicker("Birth date", selection: $birthDate, in: ...Date.now, displayedComponents: .date)
            }
            .scrollIndicators(.hidden)
            .navigationTitle("New pet")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        store.add(Pet(name: name, species: species, breed: breed, birthDate: birthDate))
                        dismiss()
                    }
                    .disabled(!canSave)
                }
            }
        }
    }
}

#Preview {
    AddPetView()
        .environment(PetStore())
}
