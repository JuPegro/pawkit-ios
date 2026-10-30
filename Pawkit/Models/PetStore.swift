import Observation
import UIKit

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

#if DEBUG
extension PetStore {
    /// Dos mascotas de ejemplo con foto (Milo y Max) para ver el Inicio y Mis mascotas con datos.
    /// Solo en Debug; las fotos de Milo son locales y, si faltan, queda el ícono de la especie.
    static var demo: PetStore {
        func media(_ names: [String]) -> [PetMedia] {
            names.compactMap { UIImage(named: $0)?.downscaledJPEG() }.map(PetMedia.photo)
        }
        let calendar = Calendar.current
        return PetStore(pets: [
            Pet(name: "Milo", species: .cat, breed: "Maine Coon",
                birthDate: calendar.date(byAdding: .year, value: -3, to: .now)!, sex: .male, weightKg: 6.2,
                isNeutered: true, media: media(["milo-portrait", "milo-sitting", "milo-brush"])),
            Pet(name: "Max", species: .dog, breed: "Golden Retriever",
                birthDate: calendar.date(byAdding: .year, value: -2, to: .now)!, sex: .male, weightKg: 28,
                media: media(["max-portrait", "max-smile", "max-sitting", "max-kid"])),
        ])
    }
}
#endif
