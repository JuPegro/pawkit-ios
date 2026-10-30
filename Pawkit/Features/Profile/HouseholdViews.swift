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

/// Sección del formulario de información personal: qué animales, tamaños y edades le
/// interesa adoptar al usuario.
struct AdoptionInterestsSection: View {
    @AppStorage(AdoptionInterests.key) private var interests = AdoptionInterests()

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Adoption interests")
                .font(.headline)
            SettingsCard {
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
                    group("Age") {
                        ForEach(AdoptionInterests.Age.allCases) { age in
                            InterestChip(title: age.title, isOn: interests.ages.contains(age)) {
                                interests.ages.formSymmetricDifference([age])
                            }
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(16)
            }
            SettingsNote("Pick everything that fits your home. You can change it anytime.")
        }
    }

    private func group<Chips: View>(_ title: LocalizedStringKey, @ViewBuilder chips: () -> Chips) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.subheadline)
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
                                Text(verbatim: owner.name)
                                    .font(.subheadline.weight(.semibold))
                                Text(owner.relation.title)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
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
                Button { adds = true } label: {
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
        .sheet(isPresented: $adds) { CoOwnerEditor() }
        .sheet(item: $editing) { CoOwnerEditor(owner: $0) }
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
            .confirmationDialog("Remove \(owner.name)?", isPresented: $confirmsRemove, titleVisibility: .visible) {
                Button("Remove co-owner", role: .destructive) {
                    owners.remove(owner)
                    dismiss()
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
