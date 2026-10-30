import SwiftUI

/// Qué le interesa adoptar al usuario: animales y tamaños. Se guarda como JSON en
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

    var animals: Set<Animal> = []
    var sizes: Set<Size> = []

    init() {}

    var isEmpty: Bool { animals.isEmpty && sizes.isEmpty }

    /// Títulos de todo lo elegido, en el orden de las opciones.
    var titles: [LocalizedStringResource] {
        Animal.allCases.filter(animals.contains).map(\.title)
            + Size.allCases.filter(sizes.contains).map(\.title)
    }

    // Con `RawRepresentable` el `==` por defecto compara `rawValue`, y el JSON de un `Set` no
    // tiene orden fijo: se compara por campos.
    static func == (lhs: Self, rhs: Self) -> Bool {
        lhs.animals == rhs.animals && lhs.sizes == rhs.sizes
    }

    /// Se guardan como listas ordenadas para que el JSON sea siempre el mismo.
    private struct Stored: Codable {
        var animals: [Animal]
        var sizes: [Size]
    }

    init?(rawValue: String) {
        guard let data = rawValue.data(using: .utf8),
              let stored = try? JSONDecoder().decode(Stored.self, from: data) else { return nil }
        animals = Set(stored.animals)
        sizes = Set(stored.sizes)
    }

    var rawValue: String {
        let stored = Stored(animals: Animal.allCases.filter(animals.contains),
                            sizes: Size.allCases.filter(sizes.contains))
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

        /// La relación vista desde la otra persona (si soy su padre, es mi hijo).
        var inverse: Self {
            switch self {
            case .child: .parent
            case .parent: .child
            default: self
            }
        }
    }

    var id = UUID()
    var name: String
    var relation: Relation
    var email = ""
    var phone = ""
    /// Cuenta de Pawkit encontrada con su teléfono o correo; nil si aún no está registrado.
    var accountID: String?
    /// Con cuenta, queda pendiente hasta que la otra persona acepta la invitación.
    var invite: Invite?

    enum Invite: String, Codable {
        case pending, accepted, declined
    }

    /// Estado efectivo: los guardados con cuenta antes de que existieran las invitaciones
    /// cuentan como pendientes.
    var inviteStatus: Invite? {
        invite ?? (accountID == nil ? nil : .pending)
    }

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

    /// Mientras no hay servidor: marca como aceptadas las invitaciones pendientes.
    mutating func acceptPendingInvites() {
        for index in items.indices where items[index].inviteStatus == .pending {
            items[index].invite = .accepted
        }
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

/// Usuario registrado en Pawkit, tal como lo devuelve la búsqueda de co-dueños.
struct RegisteredUser: Equatable {
    let id: String
    let name: String
    let phone: String
    let email: String
}

/// Busca usuarios registrados por teléfono o correo. Todavía no hay servidor de cuentas: usa una
/// lista de prueba con la misma interfaz que tendrá la búsqueda real.
enum UserDirectory {
    static let demoUsers = [
        MockAccounts.jupegro,
        MockAccounts.tester,
        RegisteredUser(id: "u-ana", name: "Ana Gómez", phone: "+1 809 555 0101", email: "ana@example.com"),
        RegisteredUser(id: "u-carlos", name: "Carlos Ruiz", phone: "+1 809 555 0102", email: "carlos@example.com"),
        RegisteredUser(id: "u-sofia", name: "Sofía Peña", phone: "+1 829 555 0103", email: "sofia@example.com"),
    ]

    /// `true` si parece un correo; si no, se trata como teléfono.
    static func isEmail(_ query: String) -> Bool { query.contains("@") }

    /// Solo los dígitos, sin el código de país de 1 dígito si sobra (809 555 0101 = +1 809…).
    static func digits(_ phone: String) -> String {
        let digits = phone.filter(\.isNumber)
        return digits.count == 11 && digits.hasPrefix("1") ? String(digits.dropFirst()) : digits
    }

    /// Busca por teléfono o correo; `excluding` deja fuera a la cuenta actual (uno mismo).
    static func find(_ query: String, excluding accountID: String = "") async -> RegisteredUser? {
        try? await Task.sleep(for: .milliseconds(600))
        return match(query).flatMap { $0.id == accountID ? nil : $0 }
    }

    static func match(_ query: String) -> RegisteredUser? {
        let query = query.trimmingCharacters(in: .whitespaces)
        guard !query.isEmpty else { return nil }
        if isEmail(query) {
            return demoUsers.first { $0.email.caseInsensitiveCompare(query) == .orderedSame }
        }
        let wanted = digits(query)
        guard wanted.count >= 7 else { return nil }
        return demoUsers.first { digits($0.phone) == wanted }
    }
}

/// Invitación de co-dueño entre dos cuentas.
struct Invitation: Codable, Identifiable, Equatable {
    var id = UUID()
    /// El co-dueño guardado en la lista de quien invita.
    let coOwnerID: UUID
    let fromID: String
    let fromName: String
    let toID: String
    /// Relación según quien invita (p. ej. "es mi hijo").
    let relation: CoOwner.Relation
    var status: CoOwner.Invite = .pending
}

/// "Servidor" de invitaciones mientras no hay backend: vive en `UserDefaults.standard`, que
/// comparten todas las cuentas de este teléfono, así una cuenta ve lo que le envió la otra.
struct InviteServer: Equatable, RawRepresentable {
    static let key = "mockServer.invitations"

    var items: [Invitation] = []

    init(items: [Invitation] = []) { self.items = items }

    static func == (lhs: Self, rhs: Self) -> Bool { lhs.items == rhs.items }

    mutating func send(_ invitation: Invitation) {
        items.removeAll { $0.coOwnerID == invitation.coOwnerID }
        items.append(invitation)
    }

    mutating func respond(to id: Invitation.ID, with status: CoOwner.Invite) {
        guard let index = items.firstIndex(where: { $0.id == id }) else { return }
        items[index].status = status
    }

    /// Estado de la invitación que corresponde a un co-dueño de quien invita.
    func status(forCoOwner id: CoOwner.ID) -> CoOwner.Invite? {
        items.last { $0.coOwnerID == id }?.status
    }

    /// Invitaciones sin responder que recibió una cuenta.
    func pending(for accountID: String) -> [Invitation] {
        items.filter { $0.toID == accountID && $0.status == .pending }
    }

    init?(rawValue: String) {
        guard let data = rawValue.data(using: .utf8),
              let items = try? JSONDecoder().decode([Invitation].self, from: data) else { return nil }
        self.items = items
    }

    var rawValue: String {
        (try? JSONEncoder().encode(items)).flatMap { String(data: $0, encoding: .utf8) } ?? "[]"
    }
}
