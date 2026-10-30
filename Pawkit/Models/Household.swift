import SwiftUI

/// Qué le interesa adoptar al usuario: animales, tamaños y edades. Se guarda como JSON en
/// `@AppStorage`. No es `Codable` a propósito: con `RawRepresentable` el `Codable` de la
/// biblioteca estándar codifica vía `rawValue` y entraría en un bucle.
struct AdoptionInterests: Equatable, RawRepresentable {
    static let key = "adoptionInterests"

    enum Animal: String, Codable, CaseIterable, Identifiable {
        case dog, cat, bird, rabbit, other
        var id: Self { self }

        var title: LocalizedStringResource {
            switch self {
            case .dog: "Dogs"
            case .cat: "Cats"
            case .bird: "Birds"
            case .rabbit: "Rabbits"
            case .other: "Other pets"
            }
        }

        var symbol: String {
            switch self {
            case .dog: "dog.fill"
            case .cat: "cat.fill"
            case .bird: "bird.fill"
            case .rabbit: "hare.fill"
            case .other: "pawprint.fill"
            }
        }
    }

    enum Size: String, Codable, CaseIterable, Identifiable {
        case small, medium, large
        var id: Self { self }

        var title: LocalizedStringResource {
            switch self {
            case .small: "Small"
            case .medium: "Medium"
            case .large: "Large"
            }
        }
    }

    enum Age: String, Codable, CaseIterable, Identifiable {
        case baby, young, adult, senior
        var id: Self { self }

        var title: LocalizedStringResource {
            switch self {
            case .baby: "Puppy or kitten"
            case .young: "Young"
            case .adult: "Adult"
            case .senior: "Senior"
            }
        }
    }

    var animals: Set<Animal> = []
    var sizes: Set<Size> = []
    var ages: Set<Age> = []

    init() {}

    var isEmpty: Bool { animals.isEmpty && sizes.isEmpty && ages.isEmpty }

    /// Títulos de todo lo elegido, en el orden de las opciones.
    var titles: [LocalizedStringResource] {
        Animal.allCases.filter(animals.contains).map(\.title)
            + Size.allCases.filter(sizes.contains).map(\.title)
            + Age.allCases.filter(ages.contains).map(\.title)
    }

    // Con `RawRepresentable` el `==` por defecto compara `rawValue`, y el JSON de un `Set` no
    // tiene orden fijo: se compara por campos.
    static func == (lhs: Self, rhs: Self) -> Bool {
        lhs.animals == rhs.animals && lhs.sizes == rhs.sizes && lhs.ages == rhs.ages
    }

    /// Se guardan como listas ordenadas para que el JSON sea siempre el mismo.
    private struct Stored: Codable {
        var animals: [Animal]
        var sizes: [Size]
        var ages: [Age]
    }

    init?(rawValue: String) {
        guard let data = rawValue.data(using: .utf8),
              let stored = try? JSONDecoder().decode(Stored.self, from: data) else { return nil }
        animals = Set(stored.animals)
        sizes = Set(stored.sizes)
        ages = Set(stored.ages)
    }

    var rawValue: String {
        let stored = Stored(animals: Animal.allCases.filter(animals.contains),
                            sizes: Size.allCases.filter(sizes.contains),
                            ages: Age.allCases.filter(ages.contains))
        return (try? JSONEncoder().encode(stored)).flatMap { String(data: $0, encoding: .utf8) } ?? "{}"
    }
}

/// Persona con la que el usuario comparte sus mascotas.
struct CoOwner: Codable, Identifiable, Hashable {
    enum Relation: String, Codable, CaseIterable, Identifiable {
        case partner, child, parent, sibling, friend, roommate, other
        var id: Self { self }

        var title: LocalizedStringResource {
            switch self {
            case .partner: "Partner or spouse"
            case .child: "Child"
            case .parent: "Parent"
            case .sibling: "Sibling"
            case .friend: "Friend"
            case .roommate: "Roommate"
            case .other: LocalizedStringResource("relation.other", defaultValue: "Other")
            }
        }
    }

    var id = UUID()
    var name: String
    var relation: Relation
    var email = ""
    var phone = ""

    /// Colores de los avatares, derivados del id para que no cambien entre aperturas
    /// (`hashValue` cambia en cada arranque).
    private static let colors: [Color] = [.orange, .pink, .blue, .purple, .teal, .indigo]

    var color: Color {
        Self.colors[Int(id.uuid.0) % Self.colors.count]
    }

    var initials: String { UserProfile.initials(from: name) }
}

/// Lista de co-dueños guardada como JSON en `@AppStorage` (sin `Codable`, por lo mismo que
/// `AdoptionInterests`).
struct CoOwnerList: Equatable, RawRepresentable {
    static let key = "coOwners"

    var items: [CoOwner] = []

    init(items: [CoOwner] = []) { self.items = items }

    static func == (lhs: Self, rhs: Self) -> Bool { lhs.items == rhs.items }

    mutating func save(_ owner: CoOwner) {
        if let index = items.firstIndex(where: { $0.id == owner.id }) {
            items[index] = owner
        } else {
            items.append(owner)
        }
    }

    mutating func remove(_ owner: CoOwner) {
        items.removeAll { $0.id == owner.id }
    }

    init?(rawValue: String) {
        guard let data = rawValue.data(using: .utf8),
              let items = try? JSONDecoder().decode([CoOwner].self, from: data) else { return nil }
        self.items = items
    }

    var rawValue: String {
        (try? JSONEncoder().encode(items)).flatMap { String(data: $0, encoding: .utf8) } ?? "[]"
    }
}
