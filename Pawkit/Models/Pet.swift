import Foundation

enum Species: String, CaseIterable, Identifiable, Codable {
    case dog, cat, bird, other

    var id: String { rawValue }

    var title: LocalizedStringResource {
        switch self {
        case .dog: "Dog"
        case .cat: "Cat"
        case .bird: "Bird"
        case .other: "Other"
        }
    }

    var symbol: String {
        switch self {
        case .dog: "dog.fill"
        case .cat: "cat.fill"
        case .bird: "bird.fill"
        case .other: "pawprint.fill"
        }
    }
}

enum PetSex: String, CaseIterable, Identifiable, Codable {
    case female, male

    var id: String { rawValue }

    var title: LocalizedStringResource {
        switch self {
        case .female: "Female"
        case .male: "Male"
        }
    }
}

struct Pet: Identifiable, Hashable, Codable {
    let id: UUID
    var name: String
    var species: Species
    /// Lo que escribió el usuario cuando la especie es "Otro" (p. ej. "Hurón").
    var otherSpecies = ""
    var breed: String
    var birthDate: Date
    var sex: PetSex?
    /// Siempre en kilos; la vista lo muestra en libras si el teléfono usa el sistema imperial.
    var weightKg: Double?
    var isNeutered = false
    var microchip = ""
    /// Foto ya reducida (JPEG), para la tarjeta y el avatar de la mascota.
    var photo: Data?

    init(id: UUID = UUID(), name: String, species: Species, otherSpecies: String = "", breed: String,
         birthDate: Date, sex: PetSex? = nil, weightKg: Double? = nil, isNeutered: Bool = false, microchip: String = "",
         photo: Data? = nil) {
        self.id = id
        self.name = name
        self.species = species
        self.otherSpecies = otherSpecies
        self.breed = breed
        self.birthDate = birthDate
        self.sex = sex
        self.weightKg = weightKg
        self.isNeutered = isNeutered
        self.microchip = microchip
        self.photo = photo
    }

    func age(at date: Date = .now, calendar: Calendar = .current) -> Int {
        calendar.dateComponents([.year], from: birthDate, to: date).year ?? 0
    }
}
