import Foundation

enum Species: String, CaseIterable, Identifiable, Codable {
    case dog = "Perro"
    case cat = "Gato"
    case bird = "Ave"
    case other = "Otro"

    var id: String { rawValue }

    var symbol: String {
        switch self {
        case .dog: "dog.fill"
        case .cat: "cat.fill"
        case .bird: "bird.fill"
        case .other: "pawprint.fill"
        }
    }
}

struct Pet: Identifiable, Hashable, Codable {
    let id: UUID
    var name: String
    var species: Species
    var breed: String
    var birthDate: Date

    init(id: UUID = UUID(), name: String, species: Species, breed: String, birthDate: Date) {
        self.id = id
        self.name = name
        self.species = species
        self.breed = breed
        self.birthDate = birthDate
    }

    func age(at date: Date = .now, calendar: Calendar = .current) -> Int {
        calendar.dateComponents([.year], from: birthDate, to: date).year ?? 0
    }
}
