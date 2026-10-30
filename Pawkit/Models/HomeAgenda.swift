import Foundation

/// Próxima cita de una mascota, para el Inicio.
struct UpcomingVisit: Identifiable {
    let id = UUID()
    let title: LocalizedStringResource
    let vet: String
    let date: Date
    let petName: String
    let symbol: String
}

/// Recordatorio de salud (vacuna, desparasitación, medicina).
struct HealthReminder: Identifiable {
    let id = UUID()
    let title: LocalizedStringResource
    let petName: String
    let due: Date
    let symbol: String
}

/// Agenda de ejemplo del Inicio mientras no hay citas ni historial reales. Usa los nombres de
/// las mascotas del usuario (o unos de relleno si aún no tiene).
enum HomeAgenda {
    private static func inDays(_ days: Int) -> Date {
        Calendar.current.date(byAdding: .day, value: days, to: .now) ?? .now
    }

    /// Nombres de relleno si el usuario aún no tiene mascotas.
    static let fallbackNames = ("Luna", "Michi")

    private static func names(_ pets: [Pet]) -> (String, String) {
        let first = pets.first?.name ?? fallbackNames.0
        let second = pets.dropFirst().first?.name ?? pets.first?.name ?? fallbackNames.1
        return (first, second)
    }

    static func visits(for pets: [Pet]) -> [UpcomingVisit] {
        let (first, second) = names(pets)
        return [
            UpcomingVisit(title: "Annual wellness check", vet: "Dr. Ana Reyes", date: inDays(5),
                          petName: first, symbol: "stethoscope"),
            UpcomingVisit(title: "Vaccination visit", vet: "Dr. Luis Mejía", date: inDays(9),
                          petName: second, symbol: "syringe.fill"),
        ]
    }

    static func reminders(for pets: [Pet]) -> [HealthReminder] {
        let (first, second) = names(pets)
        return [
            HealthReminder(title: "Rabies vaccine", petName: first, due: inDays(12), symbol: "syringe"),
            HealthReminder(title: "Flea & tick treatment", petName: second, due: inDays(18), symbol: "heart.text.square"),
            HealthReminder(title: "Deworming", petName: first, due: inDays(30), symbol: "hand.raised"),
        ]
    }
}
