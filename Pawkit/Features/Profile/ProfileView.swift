import SwiftUI

/// Pestaña Perfil: cuenta, aviso para agregar teléfono, mascotas y seguidos, vistos
/// recientemente, ajustes y cerrar sesión. Tarjetas blancas limpias sobre el fondo verde.
struct ProfileView: View {
    @Environment(PetStore.self) private var pets
    @Environment(RecentlyViewedStore.self) private var recentlyViewed
    @Environment(\.openURL) private var openURL

    @AppStorage("signInProvider") private var signInProvider = ""
    @AppStorage(UserProfile.nameKey) private var name = ""
    @AppStorage(UserProfile.emailKey) private var email = ""
    @AppStorage(UserProfile.phoneKey) private var phone = ""
    @AppStorage("notificationsEnabled") private var notificationsEnabled = true

    @State private var isEditing = false
    @State private var isAddingPet = false
    @State private var confirmsSignOut = false
    @State private var openedProduct: Product?

    private static let supportEmail = URL(string: "mailto:support@pawkit.app")!
    private static let cardRadius: CGFloat = 26

    /// Cuentas y tiendas que sigue el usuario en el feed, sin repetir.
    private static let following: [FeedAuthor] = {
        var seen = Set<String>()
        return FeedCatalog.items.compactMap { item -> FeedAuthor? in
            switch item {
            case .post(let post) where post.author.isFollowed:
                return post.author
            case .shop(let shop) where shop.isFollowed:
                return FeedAuthor(name: shop.name, initials: UserProfile.initials(from: shop.name),
                                  color: Theme.green, isFollowed: true)
            default:
                return nil
            }
        }
        .filter { seen.insert($0.name).inserted }
    }()

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    accountCard
                    if phone.isEmpty { phoneCard }
                    HStack(spacing: 14) {
                        petsTile
                        followingTile
                    }
                    if !recentlyViewed.products.isEmpty { recentlyViewedSection }
                    settingsSection
                    footer
                }
                .padding(.horizontal, 16)
                .padding(.top, 12)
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
            .navigationDestination(item: $openedProduct) { ProductDetailView(product: $0) }
            .sheet(isPresented: $isEditing) { PersonalInfoView() }
            .sheet(isPresented: $isAddingPet) { AddPetView() }
            .confirmationDialog("Sign out of Pawkit?", isPresented: $confirmsSignOut, titleVisibility: .visible) {
                Button("Sign out", role: .destructive) {
                    withAnimation(.easeInOut(duration: 0.35)) { signInProvider = "" }
                }
            }
        }
    }

    private func card<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        content()
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color(.systemBackground))
            .cardStyle(cornerRadius: Self.cardRadius)
    }

    // MARK: - Cuenta

    private var accountCard: some View {
        Button { isEditing = true } label: {
            card {
                HStack(spacing: 14) {
                    UserAvatar(size: 56)
                    VStack(alignment: .leading, spacing: 2) {
                        Group {
                            if name.isEmpty { Text("Add your name") } else { Text(verbatim: name) }
                        }
                        .font(.title3.weight(.semibold))
                        .foregroundStyle(.primary)
                        subtitle
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                    Spacer(minLength: 8)
                    IconlyImage(.chevronRight, size: 18)
                        .foregroundStyle(.secondary)
                }
                .padding(16)
            }
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder private var subtitle: some View {
        if !email.isEmpty {
            Text(verbatim: email)
        } else {
            switch SignInProvider(rawValue: signInProvider) {
            case .apple: Text("Signed in with Apple")
            case .google: Text("Signed in with Google")
            case nil: Text("Personal information")
            }
        }
    }

    // MARK: - Teléfono

    private var phoneCard: some View {
        card {
            VStack(alignment: .leading, spacing: 18) {
                HStack(alignment: .top, spacing: 16) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Book visits faster")
                            .font(.title3.weight(.semibold))
                        Text("Add a phone number so your vet can confirm appointments by text.")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    Spacer(minLength: 0)
                    phoneArt
                }
                Button { isEditing = true } label: {
                    Text("Add phone")
                        .font(.headline)
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(Theme.green, in: Capsule())
                }
                .buttonStyle(.plain)
            }
            .padding(18)
        }
    }

    /// Teléfono pequeño con un mensaje, en los verdes de la marca.
    private var phoneArt: some View {
        RoundedRectangle(cornerRadius: 9, style: .continuous)
            .fill(LinearGradient(colors: [Theme.green, Theme.greenDark], startPoint: .top, endPoint: .bottom))
            .frame(width: 40, height: 74)
            .overlay {
                IconlyImage(.chat, style: .bold, size: 20)
                    .foregroundStyle(.white)
            }
            .overlay(alignment: .topTrailing) {
                Circle()
                    .fill(Theme.highlight)
                    .frame(width: 9, height: 9)
                    .offset(x: 3, y: -3)
            }
            .rotationEffect(.degrees(8))
            .padding(.trailing, 6)
            .accessibilityHidden(true)
    }

    // MARK: - Mascotas y seguidos

    private func tile<Stack: View>(_ title: LocalizedStringKey, detail: Text,
                                   @ViewBuilder stack: () -> Stack) -> some View {
        card {
            VStack(alignment: .leading, spacing: 14) {
                stack()
                    .frame(height: 52, alignment: .leading)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.headline)
                        .foregroundStyle(.primary)
                    detail
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            .padding(16)
        }
    }

    /// Círculos encimados, como una pila de avatares.
    private func bubble<Content: View>(_ index: Int, @ViewBuilder content: () -> Content) -> some View {
        content()
            .frame(width: 52, height: 52)
            .cardStyle(in: Circle(), border: .white, borderWidth: 2)
            .offset(x: CGFloat(index) * 32)
            .zIndex(Double(-index))
    }

    private var petsTile: some View {
        Button {
            if pets.pets.isEmpty { isAddingPet = true }
        } label: {
            tile("My Pets", detail: pets.pets.isEmpty ? Text("Add your first pet") : Text("\(pets.pets.count) pets")) {
                ZStack(alignment: .leading) {
                    if pets.pets.isEmpty {
                        bubble(0) {
                            Image(systemName: "plus")
                                .font(.title3.weight(.semibold))
                                .foregroundStyle(Theme.green)
                                .frame(maxWidth: .infinity, maxHeight: .infinity)
                                .background(Theme.greenLight)
                        }
                    } else {
                        ForEach(Array(pets.pets.prefix(3).enumerated()), id: \.element.id) { index, pet in
                            bubble(index) {
                                Image(systemName: pet.species.symbol)
                                    .font(.title3)
                                    .foregroundStyle(Theme.green)
                                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                                    .background(Theme.greenLight)
                            }
                        }
                    }
                }
            }
        }
        .buttonStyle(.plain)
    }

    private var followingTile: some View {
        tile("Following", detail: Text("\(Self.following.count) accounts")) {
            ZStack(alignment: .leading) {
                ForEach(Array(Self.following.prefix(3).enumerated()), id: \.offset) { index, author in
                    bubble(index) {
                        Text(verbatim: author.initials)
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                            .background(author.color.gradient)
                    }
                }
            }
        }
    }

    // MARK: - Vistos recientemente

    private var recentlyViewedSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Recently viewed")
                .font(.title2.weight(.bold))
            ScrollView(.horizontal) {
                HStack(spacing: 12) {
                    ForEach(recentlyViewed.products) { product in
                        Button { openedProduct = product } label: {
                            ProductImage(product: product)
                                .frame(width: 128, height: 128)
                                .background(Color(.systemBackground))
                                .overlay(alignment: .topLeading) {
                                    Text(verbatim: product.price.dollars)
                                        .font(.caption.weight(.semibold))
                                        .foregroundStyle(.white)
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 4)
                                        .background(.black.opacity(0.45), in: Capsule())
                                        .padding(8)
                                }
                                .contentShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                                .cardStyle(cornerRadius: 22)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(Text(product.name))
                    }
                }
                .padding(.vertical, 4)
            }
            .scrollClipDisabled()
        }
        .padding(.top, 6)
    }

    // MARK: - Ajustes

    /// Una sola tarjeta con íconos sólidos y flechas; cerrar sesión va aparte, como texto.
    private var settingsSection: some View {
        VStack(spacing: 28) {
            card {
                VStack(spacing: 0) {
                    row("Personal information", icon: IconlyImage(.user, style: .bold, size: 22)) {
                        isEditing = true
                    }
                    divider
                    Toggle(isOn: $notificationsEnabled) {
                        rowLabel("Notifications", icon: IconlyImage(.notification, style: .bold, size: 22))
                    }
                    .tint(Theme.green)
                    .padding(.horizontal, 18)
                    .frame(minHeight: 58)
                    divider
                    row("Language", value: currentLanguage,
                        icon: Image(systemName: "globe.americas.fill").font(.system(size: 20))) {
                        if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
                    }
                    divider
                    row("Help & support", icon: IconlyImage(.chat, style: .bold, size: 22)) {
                        openURL(Self.supportEmail)
                    }
                }
            }
            Button { confirmsSignOut = true } label: {
                Label("Sign out", systemImage: "rectangle.portrait.and.arrow.right")
                    .font(.headline)
                    .foregroundStyle(.primary)
                    .padding(.horizontal, 24)
                    .padding(.vertical, 10)
                    .contentShape(Capsule())
            }
            .buttonStyle(.plain)
        }
        .padding(.top, 10)
    }

    private var divider: some View {
        Divider().padding(.horizontal, 18)
    }

    private func rowLabel<Icon: View>(_ title: LocalizedStringKey, icon: Icon) -> some View {
        HStack(spacing: 16) {
            icon
                .foregroundStyle(.primary)
                .frame(width: 24)
            Text(title)
                .foregroundStyle(.primary)
        }
    }

    private func row<Icon: View>(_ title: LocalizedStringKey, value: String? = nil, icon: Icon,
                                 action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack {
                rowLabel(title, icon: icon)
                Spacer()
                if let value {
                    Text(verbatim: value)
                        .foregroundStyle(.secondary)
                }
                Image(systemName: "chevron.right")
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(.primary)
            }
            .padding(.horizontal, 18)
            .frame(minHeight: 58)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    /// Versión y enlaces legales subrayados.
    private var footer: some View {
        VStack(spacing: 12) {
            Text("Version \(appVersion) (\(buildNumber))")
            HStack(spacing: 24) {
                Link("Terms of Service", destination: LegalLinks.terms)
                Link("Privacy Policy", destination: LegalLinks.privacy)
            }
            .underline()
        }
        .font(.footnote)
        .foregroundStyle(.secondary)
        .tint(.secondary)
        .frame(maxWidth: .infinity)
        .padding(.top, 8)
    }

    // MARK: - Datos

    private var currentLanguage: String {
        let code = Locale.current.language.languageCode?.identifier ?? "en"
        return Locale.current.localizedString(forLanguageCode: code)?.localizedCapitalized ?? code
    }

    private var appVersion: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0"
    }

    private var buildNumber: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "1"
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
        .environment(RecentlyViewedStore())
}
