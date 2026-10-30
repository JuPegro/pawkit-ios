import SwiftUI

/// Páginas de ajustes que se abren desde el Perfil.
enum SettingsPage: Hashable {
    case security, notifications, connections, privacy, support
    #if DEBUG
    case development
    #endif
}

extension SettingsPage {
    @ViewBuilder var destination: some View {
        switch self {
        case .security: SignInSecurityView()
        case .notifications: NotificationSettingsView()
        case .connections: ConnectionsView()
        case .privacy: DataPrivacyView()
        case .support: SupportView()
        #if DEBUG
        case .development: DevelopmentModeView()
        #endif
        }
    }
}

// MARK: - Piezas compartidas

/// Tarjeta blanca de ajustes; las filas se separan con `SettingsDivider`.
struct SettingsCard<Content: View>: View {
    @ViewBuilder var content: Content

    var body: some View {
        VStack(spacing: 0) { content }
            .frame(maxWidth: .infinity)
            .background(Color(.systemBackground))
            .cardStyle(cornerRadius: 20)
    }
}

struct SettingsDivider: View {
    var body: some View {
        Divider().padding(.horizontal, 16)
    }
}

/// Ícono sólido negro y título, como en la lista principal.
struct SettingsLabel: View {
    let title: LocalizedStringKey
    var symbol: String?
    var image: String?

    var body: some View {
        HStack(spacing: 12) {
            Group {
                if let symbol {
                    Image(systemName: symbol).font(.system(size: 16, weight: .semibold))
                } else if let image {
                    Image(image).resizable().scaledToFit().frame(width: 17, height: 17)
                }
            }
            .frame(width: 20)
            Text(title)
                .font(.subheadline)
        }
        .foregroundStyle(.primary)
    }
}

/// Fila con título, valor opcional y flecha.
struct SettingsRow: View {
    let label: SettingsLabel
    var value: Text?
    var showsChevron = true

    var body: some View {
        HStack {
            label
            Spacer()
            value?
                .font(.subheadline)
                .foregroundStyle(.secondary)
            if showsChevron {
                Image(systemName: "chevron.right")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.primary)
            }
        }
        .padding(.horizontal, 16)
        .frame(minHeight: 50)
        .contentShape(Rectangle())
    }
}

struct SettingsToggle: View {
    let label: SettingsLabel
    @Binding var isOn: Bool

    var body: some View {
        Toggle(isOn: $isOn) { label }
            .tint(Theme.green)
            .padding(.horizontal, 16)
            .frame(minHeight: 50)
    }
}

/// Fondo, márgenes y título comunes de cada página de ajustes.
struct SettingsScreen<Content: View>: View {
    let title: LocalizedStringKey
    @ViewBuilder var content: Content

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) { content }
                .padding(16)
        }
        .background(Color(.systemGroupedBackground))
        .reservesTabBarSpace()
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.visible, for: .navigationBar)
    }
}

/// Nota gris bajo una tarjeta.
struct SettingsNote: View {
    let text: LocalizedStringKey

    init(_ text: LocalizedStringKey) { self.text = text }

    var body: some View {
        Text(text)
            .font(.caption)
            .foregroundStyle(.secondary)
            .padding(.horizontal, 16)
            .padding(.top, -6)
    }
}

// MARK: - Inicio de sesión y seguridad

struct SignInSecurityView: View {
    @AppStorage("signInProvider") private var signInProvider = ""
    @AppStorage(UserProfile.emailKey) private var email = ""
    @AppStorage(UserProfile.phoneKey) private var phone = ""

    @State private var isEditing = false
    @State private var confirmsSignOut = false

    var body: some View {
        SettingsScreen(title: "Sign in & security") {
            SettingsCard {
                SettingsRow(label: SettingsLabel(title: "Signed in with", symbol: "person.badge.key.fill"),
                            value: providerName, showsChevron: false)
                SettingsDivider()
                Button { isEditing = true } label: {
                    SettingsRow(label: SettingsLabel(title: "Email", symbol: "envelope.fill"),
                                value: email.isEmpty ? Text("Add") : Text(verbatim: email))
                }
                .buttonStyle(.plain)
                SettingsDivider()
                Button { isEditing = true } label: {
                    SettingsRow(label: SettingsLabel(title: "Phone", symbol: "phone.fill"),
                                value: phone.isEmpty ? Text("Add") : Text(verbatim: phone))
                }
                .buttonStyle(.plain)
            }
            SettingsNote("Your vet uses this information to contact you about appointments.")

            SettingsCard {
                Button { confirmsSignOut = true } label: {
                    SettingsRow(label: SettingsLabel(title: "Sign out", symbol: "rectangle.portrait.and.arrow.right"))
                }
                .buttonStyle(.plain)
            }
        }
        .sheet(isPresented: $isEditing) { PersonalInfoView() }
        .confirmationDialog("Sign out of Pawkit?", isPresented: $confirmsSignOut, titleVisibility: .visible) {
            Button("Sign out", role: .destructive) {
                withAnimation(.easeInOut(duration: 0.35)) { signInProvider = "" }
            }
        }
    }

    private var providerName: Text {
        switch SignInProvider(rawValue: signInProvider) {
        case .apple: Text(verbatim: "Apple")
        case .google: Text(verbatim: "Google")
        case nil: Text("Not signed in")
        }
    }
}

// MARK: - Notificaciones

struct NotificationSettingsView: View {
    @AppStorage("notificationsEnabled") private var enabled = true
    @AppStorage("notifyAppointments") private var appointments = true
    @AppStorage("notifyVaccines") private var vaccines = true
    @AppStorage("notifyAdoptions") private var adoptions = true
    @AppStorage("notifyOrders") private var orders = true
    @AppStorage("notifyOffers") private var offers = false

    var body: some View {
        SettingsScreen(title: "Notifications") {
            SettingsCard {
                SettingsToggle(label: SettingsLabel(title: "Allow notifications", symbol: "bell.fill"), isOn: $enabled)
            }
            SettingsCard {
                SettingsToggle(label: SettingsLabel(title: "Appointment reminders", symbol: "calendar"), isOn: $appointments)
                SettingsDivider()
                SettingsToggle(label: SettingsLabel(title: "Vaccine reminders", symbol: "syringe.fill"), isOn: $vaccines)
                SettingsDivider()
                SettingsToggle(label: SettingsLabel(title: "Adoption updates", symbol: "pawprint.fill"), isOn: $adoptions)
                SettingsDivider()
                SettingsToggle(label: SettingsLabel(title: "Order updates", symbol: "shippingbox.fill"), isOn: $orders)
                SettingsDivider()
                SettingsToggle(label: SettingsLabel(title: "Offers & promotions", symbol: "tag.fill"), isOn: $offers)
            }
            .disabled(!enabled)
            .opacity(enabled ? 1 : 0.5)
        }
    }
}

// MARK: - Conexiones

struct ConnectionsView: View {
    @AppStorage("signInProvider") private var signInProvider = ""

    var body: some View {
        SettingsScreen(title: "Connections") {
            SettingsCard {
                SettingsRow(label: SettingsLabel(title: "Apple", symbol: "apple.logo"),
                            value: status(for: .apple), showsChevron: false)
                SettingsDivider()
                SettingsRow(label: SettingsLabel(title: "Google", image: "google-logo"),
                            value: status(for: .google), showsChevron: false)
            }
            SettingsNote("Accounts you can use to sign in to Pawkit.")
        }
    }

    private func status(for provider: SignInProvider) -> Text {
        signInProvider == provider.rawValue ? Text("Connected").foregroundStyle(Theme.green)
                                            : Text("Not connected")
    }
}

// MARK: - Datos y privacidad

struct DataPrivacyView: View {
    @AppStorage("signInProvider") private var signInProvider = ""
    @State private var clearedSearches = false
    @State private var confirmsDelete = false

    var body: some View {
        SettingsScreen(title: "Data & privacy") {
            SettingsCard {
                Link(destination: LegalLinks.privacy) {
                    SettingsRow(label: SettingsLabel(title: "Privacy Policy", symbol: "hand.raised.fill"))
                }
                SettingsDivider()
                Link(destination: LegalLinks.terms) {
                    SettingsRow(label: SettingsLabel(title: "Terms of Service", symbol: "doc.text.fill"))
                }
            }
            SettingsCard {
                Button {
                    UserDefaults.standard.removeObject(forKey: "pawkit_recent_searches")
                    withAnimation(.snappy) { clearedSearches = true }
                } label: {
                    SettingsRow(label: SettingsLabel(title: "Clear search history", symbol: "magnifyingglass"),
                                value: clearedSearches ? Text("Cleared") : nil, showsChevron: false)
                }
                .buttonStyle(.plain)
                .disabled(clearedSearches)
            }
            SettingsCard {
                Button { confirmsDelete = true } label: {
                    SettingsRow(label: SettingsLabel(title: "Delete account", symbol: "trash.fill"), showsChevron: false)
                        .foregroundStyle(.red)
                }
                .buttonStyle(.plain)
            }
            SettingsNote("Deleting your account removes your profile from this device and signs you out.")
        }
        .confirmationDialog("Delete your account?", isPresented: $confirmsDelete, titleVisibility: .visible) {
            Button("Delete account", role: .destructive) {
                for key in [UserProfile.nameKey, UserProfile.emailKey, UserProfile.phoneKey, "pawkit_recent_searches"] {
                    UserDefaults.standard.removeObject(forKey: key)
                }
                withAnimation(.easeInOut(duration: 0.35)) { signInProvider = "" }
            }
        } message: {
            Text("This can't be undone.")
        }
    }
}

// MARK: - Soporte

struct SupportView: View {
    private static let email = URL(string: "mailto:support@pawkit.app")!
    private static let report = URL(string: "mailto:support@pawkit.app?subject=Problem%20report")!
    private static let helpCenter = URL(string: "https://pawkit.app/help")!

    var body: some View {
        SettingsScreen(title: "Support") {
            SettingsCard {
                Link(destination: Self.helpCenter) {
                    SettingsRow(label: SettingsLabel(title: "Help center", symbol: "questionmark.circle.fill"))
                }
                SettingsDivider()
                Link(destination: Self.email) {
                    SettingsRow(label: SettingsLabel(title: "Contact us", symbol: "envelope.fill"))
                }
                SettingsDivider()
                Link(destination: Self.report) {
                    SettingsRow(label: SettingsLabel(title: "Report a problem", symbol: "exclamationmark.bubble.fill"))
                }
            }
            SettingsNote("We usually reply within one business day.")
        }
    }
}

// MARK: - Modo desarrollo

#if DEBUG
/// Solo en Debug: interruptores de funciones ocultas y datos de la app.
struct DevelopmentModeView: View {
    @AppStorage("devBodyAnalysis") private var bodyAnalysis = false
    @State private var resetDone = false

    var body: some View {
        SettingsScreen(title: "Development mode") {
            SettingsCard {
                SettingsToggle(label: SettingsLabel(title: "Body Analysis", symbol: "dog.fill"), isOn: $bodyAnalysis)
            }
            SettingsNote("Shows Body Analysis in the Home avatar menu.")
            SettingsCard {
                Button {
                    for key in [UserProfile.nameKey, UserProfile.emailKey, UserProfile.phoneKey] {
                        UserDefaults.standard.removeObject(forKey: key)
                    }
                    withAnimation(.snappy) { resetDone = true }
                } label: {
                    SettingsRow(label: SettingsLabel(title: "Reset profile data", symbol: "arrow.counterclockwise"),
                                value: resetDone ? Text("Cleared") : nil, showsChevron: false)
                }
                .buttonStyle(.plain)
            }
            SettingsCard {
                SettingsRow(label: SettingsLabel(title: "Bundle ID", symbol: "shippingbox.fill"),
                            value: Text(verbatim: Bundle.main.bundleIdentifier ?? "–"), showsChevron: false)
            }
        }
    }
}
#endif
