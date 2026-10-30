import SwiftUI

/// Pestaña Perfil: datos del usuario, resumen, sus mascotas, ajustes, soporte y cerrar sesión.
struct ProfileView: View {
    @Environment(PetStore.self) private var pets
    @Environment(CartStore.self) private var cart
    @Environment(\.openURL) private var openURL

    @AppStorage("signInProvider") private var signInProvider = ""
    @AppStorage(UserProfile.nameKey) private var name = ""
    @AppStorage(UserProfile.emailKey) private var email = ""
    @AppStorage("notificationsEnabled") private var notificationsEnabled = true

    @State private var isEditing = false
    @State private var isAddingPet = false
    @State private var confirmsSignOut = false

    private static let supportEmail = URL(string: "mailto:support@pawkit.app")!

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    header
                    stats
                    petsSection
                    section("Account") {
                        row(icon: .user, title: "Personal information") { isEditing = true }
                        divider
                        toggleRow(icon: .notification, title: "Notifications", isOn: $notificationsEnabled)
                        divider
                        row(icon: .location, title: "Language", value: currentLanguage) {
                            if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
                        }
                    }
                    section("Support") {
                        row(icon: .chat, title: "Help & support") { openURL(Self.supportEmail) }
                        divider
                        row(icon: .ticketStar, title: "Terms of Service") { openURL(LegalLinks.terms) }
                        divider
                        row(icon: .shieldDone, title: "Privacy Policy") { openURL(LegalLinks.privacy) }
                    }
                    signOutButton
                    Text("Pawkit \(appVersion)")
                        .font(.footnote)
                        .foregroundStyle(.tertiary)
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 16)
            }
            .background(alignment: .top) {
                HomeBackground()
                    .frame(height: 900)
                    .padding(.top, -260)
                    .allowsHitTesting(false)
            }
            .background(Color(.systemGroupedBackground))
            .reservesTabBarSpace()
            .toolbar(.hidden, for: .navigationBar)
            .sheet(isPresented: $isEditing) { PersonalInfoView() }
            .sheet(isPresented: $isAddingPet) { AddPetView() }
            .confirmationDialog("Sign out of Pawkit?", isPresented: $confirmsSignOut, titleVisibility: .visible) {
                Button("Sign out", role: .destructive) {
                    withAnimation(.easeInOut(duration: 0.35)) { signInProvider = "" }
                }
            }
        }
    }

    // MARK: - Encabezado

    private var header: some View {
        VStack(spacing: 10) {
            UserAvatar(size: 92)
                .padding(.bottom, 4)
            if name.isEmpty {
                Button("Add your name") { isEditing = true }
                    .font(.title2.weight(.bold))
                    .foregroundStyle(Theme.greenDark)
            } else {
                Text(verbatim: name)
                    .font(.title2.weight(.bold))
            }
            if !email.isEmpty {
                Text(verbatim: email)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            if let provider = SignInProvider(rawValue: signInProvider) {
                Label {
                    switch provider {
                    case .apple: Text("Signed in with Apple")
                    case .google: Text("Signed in with Google")
                    }
                } icon: {
                    IconlyImage(.shieldDone, style: .bold, size: 14)
                }
                .font(.footnote.weight(.medium))
                .foregroundStyle(Theme.greenDark)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(.white.opacity(0.7), in: Capsule())
            }
            Button { isEditing = true } label: {
                Text("Edit profile")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 22)
                    .padding(.vertical, 10)
                    .background(Theme.green, in: Capsule())
            }
            .buttonStyle(.plain)
            .padding(.top, 4)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 24)
    }

    // MARK: - Resumen

    private var stats: some View {
        HStack(spacing: 0) {
            stat(value: pets.pets.count, label: "Pets", icon: .paw)
            Divider().frame(height: 36)
            stat(value: 0, label: "Appointments", icon: .calendar)
            Divider().frame(height: 36)
            stat(value: cart.itemCount, label: "In cart", icon: .buy)
        }
        .padding(.vertical, 16)
        .background(Color(.systemBackground))
        .cardStyle(cornerRadius: 20)
    }

    private func stat(value: Int, label: LocalizedStringKey, icon: Iconly) -> some View {
        VStack(spacing: 4) {
            IconlyImage(icon, style: .bold, size: 20)
                .foregroundStyle(Theme.green)
            Text(value, format: .number)
                .font(.title3.weight(.bold))
            Text(label)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
    }

    // MARK: - Mascotas

    private var petsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("My Pets")
                .font(.title3.weight(.semibold))
            ScrollView(.horizontal) {
                HStack(spacing: 12) {
                    ForEach(pets.pets) { pet in
                        VStack(spacing: 6) {
                            Image(systemName: pet.species.symbol)
                                .font(.title2)
                                .foregroundStyle(Theme.green)
                                .frame(width: 64, height: 64)
                                .background(Theme.greenLight, in: Circle())
                            Text(verbatim: pet.name)
                                .font(.subheadline.weight(.medium))
                                .lineLimit(1)
                        }
                        .frame(width: 76)
                    }
                    Button { isAddingPet = true } label: {
                        VStack(spacing: 6) {
                            Image(systemName: "plus")
                                .font(.title2.weight(.semibold))
                                .foregroundStyle(Theme.green)
                                .frame(width: 64, height: 64)
                                .background(Color(.systemBackground))
                                .cardStyle(in: Circle(), border: Theme.green.opacity(0.4))
                            Text("Add pet")
                                .font(.subheadline.weight(.medium))
                                .foregroundStyle(.secondary)
                        }
                        .frame(width: 76)
                    }
                    .buttonStyle(.plain)
                }
                .padding(.vertical, 4)
            }
            .scrollClipDisabled()
        }
    }

    // MARK: - Ajustes

    private func section<Content: View>(_ title: LocalizedStringKey,
                                         @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(.title3.weight(.semibold))
            VStack(spacing: 0) { content() }
                .background(Color(.systemBackground))
                .cardStyle(cornerRadius: 20)
        }
    }

    private var divider: some View {
        Divider().padding(.leading, 64)
    }

    private func rowIcon(_ icon: Iconly) -> some View {
        IconlyImage(icon, size: 20)
            .foregroundStyle(Theme.green)
            .frame(width: 36, height: 36)
            .background(Theme.greenLight, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
    }

    private func row(icon: Iconly, title: LocalizedStringKey, value: String? = nil,
                     action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 14) {
                rowIcon(icon)
                Text(title)
                    .foregroundStyle(.primary)
                Spacer()
                if let value {
                    Text(verbatim: value)
                        .foregroundStyle(.secondary)
                }
                IconlyImage(.chevronRight, size: 16)
                    .foregroundStyle(.tertiary)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func toggleRow(icon: Iconly, title: LocalizedStringKey, isOn: Binding<Bool>) -> some View {
        Toggle(isOn: isOn) {
            HStack(spacing: 14) {
                rowIcon(icon)
                Text(title)
            }
        }
        .tint(Theme.green)
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
    }

    private var signOutButton: some View {
        Button(role: .destructive) { confirmsSignOut = true } label: {
            Text("Sign out")
                .font(.headline)
                .foregroundStyle(.red)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(Color(.systemBackground))
                .cardStyle(in: Capsule())
        }
        .buttonStyle(.plain)
    }

    // MARK: - Datos

    private var currentLanguage: String {
        let code = Locale.current.language.languageCode?.identifier ?? "en"
        return Locale.current.localizedString(forLanguageCode: code)?.localizedCapitalized ?? code
    }

    private var appVersion: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0"
    }
}

/// Formulario para editar nombre, correo y teléfono.
struct PersonalInfoView: View {
    @Environment(\.dismiss) private var dismiss

    @AppStorage(UserProfile.nameKey) private var storedName = ""
    @AppStorage(UserProfile.emailKey) private var storedEmail = ""
    @AppStorage(UserProfile.phoneKey) private var storedPhone = ""

    @State private var name = ""
    @State private var email = ""
    @State private var phone = ""

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Full name", text: $name)
                        .textContentType(.name)
                    TextField("Email", text: $email)
                        .textContentType(.emailAddress)
                        .keyboardType(.emailAddress)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    TextField("Phone", text: $phone)
                        .textContentType(.telephoneNumber)
                        .keyboardType(.phonePad)
                }
            }
            .navigationTitle("Personal information")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        storedName = name.trimmingCharacters(in: .whitespaces)
                        storedEmail = email.trimmingCharacters(in: .whitespaces)
                        storedPhone = phone.trimmingCharacters(in: .whitespaces)
                        dismiss()
                    }
                }
            }
            .onAppear {
                name = storedName
                email = storedEmail
                phone = storedPhone
            }
        }
    }
}

#Preview {
    ProfileView()
        .environment(PetStore.preview)
        .environment(CartStore())
}
