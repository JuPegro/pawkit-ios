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
                TextField("Nombre", text: $name)
                Picker("Especie", selection: $species) {
                    ForEach(Species.allCases) { Text($0.rawValue).tag($0) }
                }
                TextField("Raza", text: $breed)
                DatePicker("Nacimiento", selection: $birthDate, in: ...Date.now, displayedComponents: .date)
            }
            .navigationTitle("Nueva mascota")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Guardar") {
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
