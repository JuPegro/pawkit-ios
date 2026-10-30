import Foundation

/// Datos del usuario guardados en el dispositivo (por ahora no hay backend).
enum UserProfile {
    static let nameKey = "profileName"
    static let emailKey = "profileEmail"
    static let phoneKey = "profilePhone"

    /// Iniciales para el avatar: primera letra del primer y del último nombre, p. ej. "JP".
    static func initials(from name: String) -> String {
        let words = name.split(whereSeparator: \.isWhitespace)
        let letters = [words.first, words.count > 1 ? words.last : nil].compactMap { $0?.first }
        return String(letters).uppercased()
    }
}
