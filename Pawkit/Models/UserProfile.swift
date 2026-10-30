import Foundation

/// Datos del usuario guardados en el dispositivo (por ahora no hay backend).
enum UserProfile {
    static let nameKey = "profileName"
    static let emailKey = "profileEmail"
    static let phoneKey = "profilePhone"
    /// Foto de perfil (JPEG reducido); sin foto, el avatar muestra las iniciales.
    static let photoKey = "profilePhoto"
    static let firstNameKey = "profileFirstName"
    static let lastNameKey = "profileLastName"
    static let genderKey = "profileGender"
    /// Segundos desde 1970; 0 = sin fecha.
    static let birthdayKey = "profileBirthday"

    enum Gender: String, CaseIterable, Identifiable {
        case female, male, other, preferNotToSay

        var id: Self { self }

        var title: LocalizedStringResource {
            switch self {
            // Claves propias: "Female"/"Male" ya se usan para el sexo de las mascotas (Hembra/Macho).
            case .female: LocalizedStringResource("gender.female", defaultValue: "Female")
            case .male: LocalizedStringResource("gender.male", defaultValue: "Male")
            case .other: LocalizedStringResource("gender.other", defaultValue: "Other")
            case .preferNotToSay: "Prefer not to say"
            }
        }
    }

    /// Nombre completo a partir de nombre y apellido, sin espacios sobrantes.
    static func fullName(first: String, last: String) -> String {
        [first, last].map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }.joined(separator: " ")
    }

    /// Reparte un nombre completo: la primera palabra es el nombre y el resto el apellido.
    static func splitName(_ name: String) -> (first: String, last: String) {
        let words = name.split(whereSeparator: \.isWhitespace).map(String.init)
        return (words.first ?? "", words.dropFirst().joined(separator: " "))
    }

    /// Iniciales para el avatar: primera letra del primer y del último nombre, p. ej. "JP".
    static func initials(from name: String) -> String {
        let words = name.split(whereSeparator: \.isWhitespace)
        let letters = [words.first, words.count > 1 ? words.last : nil].compactMap { $0?.first }
        return String(letters).uppercased()
    }

    /// Iniciales a mostrar: del nombre, si no la primera letra del correo y, mientras no haya
    /// datos de la cuenta real, "JP" de relleno.
    static func avatarInitials(name: String, email: String) -> String {
        let fromName = initials(from: name)
        if !fromName.isEmpty { return fromName }
        if let letter = email.first(where: \.isLetter) { return String(letter).uppercased() }
        return "JP"
    }
}
