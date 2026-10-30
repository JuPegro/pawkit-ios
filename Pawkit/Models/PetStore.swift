import Foundation
import Observation

@Observable
final class PetStore {
    private(set) var pets: [Pet]

    init(pets: [Pet] = []) {
        self.pets = pets
    }

    func add(_ pet: Pet) {
        pets.append(pet)
    }

    func remove(atOffsets offsets: IndexSet) {
        pets.remove(atOffsets: offsets)
    }

    func remove(_ pet: Pet) {
        pets.removeAll { $0.id == pet.id }
    }

    func update(_ pet: Pet) {
        guard let index = pets.firstIndex(where: { $0.id == pet.id }) else { return }
        pets[index] = pet
    }
}

extension PetStore {
    static var preview: PetStore {
        let calendar = Calendar.current
        return PetStore(pets: [
            Pet(name: "Luna", species: .dog, breed: "Labrador",
                birthDate: calendar.date(byAdding: .year, value: -3, to: .now)!),
            Pet(name: "Michi", species: .cat, breed: "Siamés",
                birthDate: calendar.date(byAdding: .year, value: -5, to: .now)!),
        ])
    }
}
