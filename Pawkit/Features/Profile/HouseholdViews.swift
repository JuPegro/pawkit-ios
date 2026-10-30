import SwiftUI

/// Etiqueta que se marca y desmarca, para elegir intereses.
struct InterestChip: View {
    let title: LocalizedStringResource
    var symbol: String?
    let isOn: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                if let symbol {
                    Image(systemName: symbol).font(.caption.weight(.semibold))
                }
                Text(title)
            }
            .font(.subheadline.weight(isOn ? .semibold : .regular))
            .foregroundStyle(isOn ? .white : .primary)
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
            .background(isOn ? AnyShapeStyle(Theme.green) : AnyShapeStyle(Color(.systemBackground)), in: Capsule())
            .cardStyle(in: Capsule(), border: isOn ? .clear : Color(.systemGray4).opacity(0.7))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isOn ? .isSelected : [])
        .sensoryFeedback(.selection, trigger: isOn)
    }
}

// MARK: - Intereses de adopción

/// Fila "Adopción" del formulario de información personal, con el mismo formato que Género.
/// Muestra un resumen; al tocarla se despliegan los animales y tamaños para elegir.
struct AdoptionInterestsRow: View {
    var labelWidth: CGFloat = 96

    @AppStorage(AdoptionInterests.key) private var interests = AdoptionInterests()
    @State private var isExpanded = false

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Button {
                withAnimation(.snappy) { isExpanded.toggle() }
            } label: {
                HStack(spacing: 12) {
                    Text("Adoption")
                        .foregroundStyle(.secondary)
                        .frame(width: labelWidth, alignment: .leading)
                    summary
                        .lineLimit(1)
                    Spacer()
                    Image(systemName: "chevron.down")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                        .rotationEffect(.degrees(isExpanded ? 180 : 0))
                }
                .font(.subheadline)
                .padding(.horizontal, 16)
                .frame(minHeight: 50)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityAddTraits(isExpanded ? .isSelected : [])

            if isExpanded {
                VStack(alignment: .leading, spacing: 14) {
                    group("Animals") {
                        ForEach(AdoptionInterests.Animal.allCases) { animal in
                            InterestChip(title: animal.title, symbol: animal.symbol,
                                         isOn: interests.animals.contains(animal)) {
                                interests.animals.formSymmetricDifference([animal])
                            }
                        }
                    }
                    group("Size") {
                        ForEach(AdoptionInterests.Size.allCases) { size in
                            InterestChip(title: size.title, isOn: interests.sizes.contains(size)) {
                                interests.sizes.formSymmetricDifference([size])
                            }
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 16)
                .padding(.bottom, 16)
                .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
        .clipped()
    }

    /// Lo elegido separado por comas, o el texto de ayuda si no hay nada.
    @ViewBuilder private var summary: some View {
        let titles = interests.titles
        if titles.isEmpty {
            Text("Add interests").foregroundStyle(.tertiary)
        } else {
            titles.dropFirst().reduce(Text(titles[0])) { $0 + Text(verbatim: ", ") + Text($1) }
                .foregroundStyle(.primary)
        }
    }

    private func group<Chips: View>(_ title: LocalizedStringKey, @ViewBuilder chips: () -> Chips) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
            FlowLayout(spacing: 8) { chips() }
        }
    }
}

// MARK: - Co-dueños

/// Sección del formulario de información personal: personas con las que el usuario comparte
/// sus mascotas.
struct CoOwnersSection: View {
    @AppStorage(CoOwnerList.key) private var owners = CoOwnerList()
    @AppStorage(InviteServer.key, store: .standard) private var server = InviteServer()
    @State private var adds = false
    @State private var editing: CoOwner?

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Co-owners")
                .font(.headline)
            SettingsCard {
                ForEach(owners.items) { owner in
                    Button { editing = owner } label: {
                        HStack(spacing: 12) {
                            Text(verbatim: owner.initials)
                                .font(.caption.weight(.bold))
                                .foregroundStyle(.white)
                                .frame(width: 32, height: 32)
                                .background(owner.color.gradient, in: Circle())
                            VStack(alignment: .leading, spacing: 1) {
                                HStack(spacing: 4) {
                                    Text(verbatim: owner.name)
                                        .font(.subheadline.weight(.semibold))
                                    if status(of: owner) == .accepted {
                                        Image(systemName: "checkmark.seal.fill")
                                            .font(.caption)
                                            .foregroundStyle(Theme.green)
                                            .accessibilityLabel(Text("On Pawkit"))
                                    }
                                }
                                if status(of: owner) == .pending {
                                    Text("\(Text(owner.relation.title)) · \(Text("Invitation pending"))")
                                        .font(.caption)
                                        .foregroundStyle(.orange)
                                } else if status(of: owner) == .declined {
                                    Text("\(Text(owner.relation.title)) · \(Text("Invitation declined"))")
                                        .font(.caption)
                                        .foregroundStyle(.red)
                                } else {
                                    Text(owner.relation.title)
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                            }
                            Spacer()
                            Image(systemName: "chevron.right")
                                .font(.caption.weight(.bold))
                        }
                        .foregroundStyle(.primary)
                        .padding(.horizontal, 16)
                        .frame(minHeight: 56)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    SettingsDivider()
                }
                Button {
                    // Sin la animación del fullScreenCover: la tarjeta entra sola sobre el fondo.
                    var transaction = Transaction()
                    transaction.disablesAnimations = true
                    withTransaction(transaction) { adds = true }
                } label: {
                    HStack(spacing: 12) {
                        Image(systemName: "plus")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(Theme.green)
                            .frame(width: 32, height: 32)
                            .background(Theme.greenLight, in: Circle())
                        Text("Add someone")
                            .font(.subheadline)
                            .foregroundStyle(.primary)
                        Spacer()
                    }
                    .padding(.horizontal, 16)
                    .frame(minHeight: 56)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
            SettingsNote("Share your pets with your partner, kids, family or friends.")
        }
        .fullScreenCover(isPresented: $adds) {
            AddCoOwnerFlow(isPresented: $adds)
                .presentationBackground(.clear)
        }
        .sheet(item: $editing) { CoOwnerEditor(owner: $0) }
    }

    /// Lo que diga el "servidor" (si la otra cuenta ya respondió) o lo guardado localmente.
    private func status(of owner: CoOwner) -> CoOwner.Invite? {
        server.status(forCoOwner: owner.id) ?? owner.inviteStatus
    }
}

/// Agregar co-dueño en dos pasos, en una tarjeta flotante sobre el teclado: primero el nombre y
/// la relación; luego teléfono o correo para buscar su cuenta de Pawkit.
struct AddCoOwnerFlow: View {
    @Binding var isPresented: Bool

    @AppStorage(CoOwnerList.key) private var owners = CoOwnerList()
    @AppStorage(InviteServer.key, store: .standard) private var server = InviteServer()
    @AppStorage(UserProfile.nameKey) private var myName = ""

    private enum Step { case name, contact }
    private enum Lookup: Equatable { case idle, searching, found(RegisteredUser), notFound }

    @State private var step = Step.name
    @State private var name = ""
    @State private var relation = CoOwner.Relation.partner
    @State private var contact = ""
    @State private var lookup = Lookup.idle
    @State private var shown = false
    @FocusState private var focused: Bool

    private var trimmedName: String { name.trimmingCharacters(in: .whitespaces) }
    private var trimmedContact: String { contact.trimmingCharacters(in: .whitespaces) }

    var body: some View {
        ZStack(alignment: .bottom) {
            Color.black.opacity(shown ? 0.25 : 0)
                .ignoresSafeArea()
                .onTapGesture(perform: close)

            if shown {
                card
                    .padding(.horizontal, 12)
                    .padding(.bottom, 8)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .onAppear {
            withAnimation(.spring(duration: 0.35, bounce: 0.15)) { shown = true }
            focused = true
        }
    }

    private var card: some View {
        VStack(alignment: .leading, spacing: 16) {
            switch step {
            case .name: nameStep
            case .contact: contactStep
            }
            buttons
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.systemBackground))
        .cardStyle(cornerRadius: 28)
        .animation(.snappy, value: step)
        .animation(.snappy, value: lookup)
    }

    // MARK: - Pasos

    private var nameStep: some View {
        VStack(alignment: .leading, spacing: 14) {
            TextField("Add a name", text: $name)
                .font(.system(size: 26, weight: .bold))
                .textContentType(.name)
                .textInputAutocapitalization(.words)
                .submitLabel(.next)
                .focused($focused)
                .onSubmit(next)
            ScrollView(.horizontal) {
                HStack(spacing: 8) {
                    ForEach(CoOwner.Relation.allCases) { option in
                        InterestChip(title: option.title, isOn: relation == option) { relation = option }
                    }
                }
                .padding(.vertical, 2)
            }
            .scrollClipDisabled()
            Text("Co-owners can help with appointments and care for your pets.")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }

    private var contactStep: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("\(trimmedName) · \(Text(relation.title))")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(.secondary)
            TextField("Phone or email", text: $contact)
                .font(.system(size: 26, weight: .bold))
                .keyboardType(.emailAddress)
                .textContentType(.telephoneNumber)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .submitLabel(.search)
                .focused($focused)
                .onSubmit(primaryAction)
                .onChange(of: contact) { lookup = .idle }

            switch lookup {
            case .idle:
                Text("We'll look for their Pawkit account so you can share your pets.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            case .searching:
                HStack(spacing: 8) {
                    ProgressView()
                    Text("Searching…")
                }
                .font(.footnote)
                .foregroundStyle(.secondary)
            case .found(let user):
                HStack(spacing: 12) {
                    Text(verbatim: UserProfile.initials(from: user.name))
                        .font(.caption.weight(.bold))
                        .foregroundStyle(.white)
                        .frame(width: 36, height: 36)
                        .background(Theme.green.gradient, in: Circle())
                    VStack(alignment: .leading, spacing: 1) {
                        Text(verbatim: user.name)
                            .font(.subheadline.weight(.semibold))
                        Label("On Pawkit", systemImage: "checkmark.seal.fill")
                            .font(.caption)
                            .foregroundStyle(Theme.green)
                        Text("They'll need to accept your invitation.")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                }
                .padding(12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Theme.greenLight, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            case .notFound:
                Text("No Pawkit account with that phone or email. We'll save them so you can invite them later.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
    }

    // MARK: - Botones

    @ViewBuilder private var buttons: some View {
        // Con cuenta encontrada se confirma deslizando: un toque no basta para invitar a alguien
        // por error. La otra persona tiene que aceptar después.
        if step == .contact, case .found(let user) = lookup {
            VStack(spacing: 10) {
                SlideToConfirm(title: "Slide to invite") { save(account: user) }
                Button("Back", action: back)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, minHeight: 36)
            }
        } else {
            actionButtons
        }
    }

    private var actionButtons: some View {
        HStack(spacing: 12) {
            Button(action: step == .name ? close : back) {
                Text(step == .name ? "Cancel" : "Back")
                    .font(.headline)
                    .foregroundStyle(.primary)
                    .frame(maxWidth: .infinity, minHeight: 48)
                    .background(Color(.systemBackground))
                    .cardStyle(in: Capsule())
            }
            .buttonStyle(.plain)

            Button(action: primaryAction) {
                Text(primaryTitle)
                    .font(.headline)
                    .foregroundStyle(primaryEnabled ? .white : .secondary)
                    .frame(maxWidth: .infinity, minHeight: 48)
                    .background(primaryEnabled ? AnyShapeStyle(Theme.green) : AnyShapeStyle(Color(.systemGray6)),
                                in: Capsule())
            }
            .buttonStyle(.plain)
            .disabled(!primaryEnabled)
        }
    }

    private var primaryTitle: LocalizedStringKey {
        switch step {
        case .name: "Next"
        case .contact:
            switch lookup {
            case .found: "Invite"
            case .notFound: "Save anyway"
            case .idle, .searching: trimmedContact.isEmpty ? "Skip" : "Find"
            }
        }
    }

    private var primaryEnabled: Bool {
        switch step {
        case .name: !trimmedName.isEmpty
        case .contact: lookup != .searching
        }
    }

    // MARK: - Acciones

    private func next() {
        guard !trimmedName.isEmpty else { return }
        step = .contact
    }

    private func back() {
        step = .name
        lookup = .idle
    }

    private func primaryAction() {
        switch step {
        case .name:
            next()
        case .contact:
            switch lookup {
            case .found(let user): save(account: user)
            case .notFound: save(account: nil)
            case .searching: break
            case .idle:
                if trimmedContact.isEmpty {
                    save(account: nil)
                } else {
                    search()
                }
            }
        }
    }

    private func search() {
        lookup = .searching
        let query = trimmedContact
        Task {
            let user = await UserDirectory.find(query, excluding: AccountSession.currentID)
            // Si cambió lo escrito mientras buscaba, se ignora el resultado.
            guard query == trimmedContact else { return }
            lookup = user.map(Lookup.found) ?? .notFound
        }
    }

    private func save(account: RegisteredUser?) {
        var owner = CoOwner(name: trimmedName, relation: relation)
        if UserDirectory.isEmail(trimmedContact) {
            owner.email = trimmedContact
        } else {
            owner.phone = trimmedContact
        }
        owner.accountID = account?.id
        owner.invite = account == nil ? nil : .pending
        owners.save(owner)
        if let account {
            let me = AccountSession.currentAccount
            server.send(Invitation(coOwnerID: owner.id, fromID: AccountSession.currentID,
                                   fromName: myName.isEmpty ? (me?.name ?? "") : myName,
                                   toID: account.id, relation: relation))
        }
        close()
    }

    private func close() {
        focused = false
        withAnimation(.easeIn(duration: 0.2)) { shown = false }
        Task {
            try? await Task.sleep(for: .milliseconds(220))
            var transaction = Transaction()
            transaction.disablesAnimations = true
            withTransaction(transaction) { isPresented = false }
        }
    }
}

/// Formulario para agregar o editar a alguien que comparte las mascotas.
struct CoOwnerEditor: View {
    @Environment(\.dismiss) private var dismiss
    @AppStorage(CoOwnerList.key) private var owners = CoOwnerList()

    @State private var owner: CoOwner
    @State private var confirmsRemove = false
    private let isNew: Bool

    init(owner: CoOwner? = nil) {
        _owner = State(initialValue: owner ?? CoOwner(name: "", relation: .partner))
        isNew = owner == nil
    }

    private var canSave: Bool {
        !owner.name.trimmingCharacters(in: .whitespaces).isEmpty
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    SettingsCard {
                        field("Name") {
                            TextField("Name", text: $owner.name)
                                .textContentType(.name)
                                .textInputAutocapitalization(.words)
                        }
                        SettingsDivider()
                        Menu {
                            Picker(selection: $owner.relation) {
                                ForEach(CoOwner.Relation.allCases) { Text($0.title).tag($0) }
                            } label: { EmptyView() }
                        } label: {
                            field("Relationship") {
                                HStack {
                                    Text(owner.relation.title).foregroundStyle(.primary)
                                    Spacer()
                                    Image(systemName: "chevron.up.chevron.down")
                                        .font(.caption.weight(.semibold))
                                        .foregroundStyle(.secondary)
                                }
                            }
                        }
                        .buttonStyle(.plain)
                        SettingsDivider()
                        field("Email") {
                            TextField("Optional", text: $owner.email)
                                .textContentType(.emailAddress)
                                .keyboardType(.emailAddress)
                                .textInputAutocapitalization(.never)
                                .autocorrectionDisabled()
                        }
                        SettingsDivider()
                        field("Phone") {
                            TextField("Optional", text: $owner.phone)
                                .textContentType(.telephoneNumber)
                                .keyboardType(.phonePad)
                        }
                    }
                    SettingsNote("Co-owners can help with appointments and care for your pets.")

                    if !isNew {
                        SettingsCard {
                            Button { confirmsRemove = true } label: {
                                Text("Remove co-owner")
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(.red)
                                    .frame(maxWidth: .infinity, minHeight: 50)
                                    .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            // En el botón: en iOS 26 el diálogo sale como globo apuntando a la
                            // vista que lo declara.
                            .confirmationDialog("Remove \(owner.name)?", isPresented: $confirmsRemove,
                                                titleVisibility: .visible) {
                                Button("Remove co-owner", role: .destructive) {
                                    owners.remove(owner)
                                    dismiss()
                                }
                            }
                        }
                    }
                }
                .padding(16)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle(isNew ? "Add co-owner" : "Edit co-owner")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        owner.name = owner.name.trimmingCharacters(in: .whitespaces)
                        owners.save(owner)
                        dismiss()
                    }
                    .disabled(!canSave)
                }
            }
        }
    }

    private func field<Value: View>(_ title: LocalizedStringKey, @ViewBuilder value: () -> Value) -> some View {
        HStack(spacing: 12) {
            Text(title)
                .foregroundStyle(.secondary)
                .frame(width: 96, alignment: .leading)
            value()
        }
        .font(.subheadline)
        .padding(.horizontal, 16)
        .frame(minHeight: 50)
        .contentShape(Rectangle())
    }
}

// MARK: - Invitaciones recibidas

/// Invitaciones de co-dueño que recibió la cuenta actual, para aceptar o rechazar.
struct IncomingInvitations: View {
    @AppStorage(InviteServer.key, store: .standard) private var server = InviteServer()
    @AppStorage(CoOwnerList.key) private var owners = CoOwnerList()

    var body: some View {
        let pending = server.pending(for: AccountSession.currentID)
        if !pending.isEmpty {
            VStack(spacing: 10) {
                ForEach(pending) { invitation in
                    card(invitation)
                }
            }
        }
    }

    private func card(_ invitation: Invitation) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 12) {
                Text(verbatim: UserProfile.initials(from: invitation.fromName))
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.white)
                    .frame(width: 40, height: 40)
                    .background(Theme.green.gradient, in: Circle())
                VStack(alignment: .leading, spacing: 2) {
                    Text("\(invitation.fromName) wants to share their pets with you")
                        .font(.subheadline.weight(.semibold))
                        .fixedSize(horizontal: false, vertical: true)
                    Text("As their \(Text(invitation.relation.title))")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            HStack(spacing: 10) {
                Button { respond(invitation, .declined) } label: {
                    Text("Decline")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.primary)
                        .frame(maxWidth: .infinity, minHeight: 40)
                        .background(Color(.systemBackground))
                        .cardStyle(in: Capsule())
                }
                .buttonStyle(.plain)
                Button { respond(invitation, .accepted) } label: {
                    Text("Accept")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity, minHeight: 40)
                        .background(Theme.green, in: Capsule())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.systemBackground))
        .cardStyle(cornerRadius: 20)
    }

    private func respond(_ invitation: Invitation, _ status: CoOwner.Invite) {
        withAnimation(.snappy) {
            server.respond(to: invitation.id, with: status)
            // Al aceptar, quien invitó también queda como co-dueño en esta cuenta.
            if status == .accepted {
                owners.save(CoOwner(name: invitation.fromName, relation: invitation.relation.inverse,
                                    accountID: invitation.fromID, invite: .accepted))
            }
        }
    }
}
