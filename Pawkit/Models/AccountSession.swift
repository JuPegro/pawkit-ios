import Foundation

/// Cuentas de prueba mientras no hay servidor de cuentas: con Apple se entra como Jupegro (la
/// cuenta principal) y con Google como la cuenta de prueba.
enum MockAccounts {
    static let jupegro = RegisteredUser(id: "u-jupegro", name: "Jupegro",
                                        phone: "+1 809 555 0100", email: "jupegro@example.com")
    static let tester = RegisteredUser(id: "u-tester", name: "Prueba Pawkit",
                                       phone: "+1 809 555 0199", email: "prueba@example.com")

    static func account(for provider: SignInProvider) -> RegisteredUser {
        provider == .apple ? jupegro : tester
    }

    static func account(id: String) -> RegisteredUser? {
        [jupegro, tester].first { $0.id == id }
    }
}

/// Sesión actual y almacenamiento por cuenta: perfil, intereses y co-dueños se guardan en una
/// suite de `UserDefaults` propia de cada cuenta (la app la inyecta con `defaultAppStorage`).
/// Lo global (sesión, idioma, ajustes de desarrollo, "servidor" de invitaciones) queda en
/// `UserDefaults.standard`.
enum AccountSession {
    static let accountKey = "currentAccountID"
    private static let migratedKey = "migratedFromSharedDefaults"

    /// Datos que antes eran globales y ahora son de cada cuenta.
    static let accountKeys = [
        UserProfile.nameKey, UserProfile.firstNameKey, UserProfile.lastNameKey, UserProfile.phoneKey,
        UserProfile.genderKey, UserProfile.birthdayKey, UserProfile.photoKey,
        AdoptionInterests.key, CoOwnerList.key, "homeCoverPhoto", "homeCoverDesign",
        "notificationsEnabled", "notifyAppointments", "notifyVaccines", "notifyAdoptions",
        "notifyOrders", "notifyOffers",
    ]

    static var currentID: String {
        UserDefaults.standard.string(forKey: accountKey) ?? ""
    }

    static var currentAccount: RegisteredUser? { MockAccounts.account(id: currentID) }

    static func store(for id: String) -> UserDefaults {
        guard !id.isEmpty, let suite = UserDefaults(suiteName: "com.jupegro.pawkit.account.\(id)") else {
            return .standard
        }
        return suite
    }

    static var current: UserDefaults { store(for: currentID) }

    /// Entra con la cuenta del proveedor: la marca como actual, pasa a Jupegro lo que había
    /// guardado antes de tener cuentas y rellena el correo (viene del inicio de sesión).
    static func signIn(with provider: SignInProvider) {
        let account = MockAccounts.account(for: provider)
        let store = store(for: account.id)

        if account == MockAccounts.jupegro, !store.bool(forKey: migratedKey) {
            for key in accountKeys where store.object(forKey: key) == nil {
                if let value = UserDefaults.standard.object(forKey: key) { store.set(value, forKey: key) }
            }
            store.set(true, forKey: migratedKey)
        }

        store.set(account.email, forKey: UserProfile.emailKey)
        if (store.string(forKey: UserProfile.nameKey) ?? "").isEmpty {
            let parts = UserProfile.splitName(account.name)
            store.set(account.name, forKey: UserProfile.nameKey)
            store.set(parts.first, forKey: UserProfile.firstNameKey)
            store.set(parts.last, forKey: UserProfile.lastNameKey)
        }
        UserDefaults.standard.set(account.id, forKey: accountKey)
    }

    static func signOut() {
        UserDefaults.standard.removeObject(forKey: accountKey)
    }
}
