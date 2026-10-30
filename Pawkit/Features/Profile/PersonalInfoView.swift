import PhotosUI
import SwiftUI

/// Información personal: avatar grande, una tarjeta con los datos e intereses de adopción (se
/// editan en el mismo lugar y se guardan solos), los co-dueños y el pie de página de Pawkit.
struct PersonalInfoView: View {
    @AppStorage(UserProfile.nameKey) private var fullName = ""
    @AppStorage(UserProfile.firstNameKey) private var firstName = ""
    @AppStorage(UserProfile.lastNameKey) private var lastName = ""
    @AppStorage(UserProfile.emailKey) private var email = ""
    @AppStorage(UserProfile.phoneKey) private var phone = ""
    @AppStorage(UserProfile.genderKey) private var gender = ""
    @AppStorage(UserProfile.birthdayKey) private var birthday = 0.0
    @AppStorage(UserProfile.photoKey) private var photo: Data?
    @State private var photoItem: PhotosPickerItem?

    @State private var editsBirthday = false
    @FocusState private var focused: Field?

    private enum Field { case first, last, phone }

    private static let labelWidth: CGFloat = 96

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                VStack(spacing: 18) {
                    photoPicker
                        .padding(.top, 4)

                    SettingsCard {
                        textRow("First name", text: $firstName, field: .first, content: .givenName)
                        SettingsDivider()
                        textRow("Last name", text: $lastName, field: .last, content: .familyName)
                        SettingsDivider()
                        emailRow
                        SettingsDivider()
                        textRow("Phone", text: $phone, field: .phone, content: .telephoneNumber, keyboard: .phonePad,
                                placeholder: "Add phone")
                        SettingsDivider()
                        genderRow
                        SettingsDivider()
                        birthdayRow
                        SettingsDivider()
                        AdoptionInterestsRow(labelWidth: Self.labelWidth)
                    }

                    CoOwnersSection()
                        .padding(.top, 6)
                }
                .padding(16)
                // Fondo propio: el de atrás es blanco en la mitad de abajo.
                .background(Color(.systemGroupedBackground))

                PawkitFooter()
                    .padding(.top, 24)
            }
        }
        // Gris arriba y blanco abajo: al estirar el scroll, debajo del pie sigue el blanco.
        .background {
            VStack(spacing: 0) {
                Color(.systemGroupedBackground)
                Color(.systemBackground)
            }
            .ignoresSafeArea()
        }
        .scrollDismissesKeyboard(.interactively)
        .reservesTabBarSpace()
        .navigationTitle("Personal information")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.visible, for: .navigationBar)
        .onAppear(perform: splitLegacyName)
        .onChange(of: firstName) { fullName = UserProfile.fullName(first: firstName, last: lastName) }
        .onChange(of: lastName) { fullName = UserProfile.fullName(first: firstName, last: lastName) }
        .sheet(isPresented: $editsBirthday) { birthdaySheet }
    }

    // MARK: - Foto

    /// El avatar abre la galería para elegir la foto de perfil; con foto, se puede quitar.
    private var photoPicker: some View {
        VStack(spacing: 8) {
            PhotosPicker(selection: $photoItem, matching: .images) {
                UserAvatar(size: 88)
                    .overlay(alignment: .bottomTrailing) {
                        IconlyImage(.camera, style: .bold, size: 14)
                            .foregroundStyle(.white)
                            .frame(width: 30, height: 30)
                            .background(Theme.green, in: Circle())
                            .overlay(Circle().strokeBorder(.white, lineWidth: 2))
                            .offset(x: 2, y: 2)
                    }
                    .contentShape(Circle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Text(photo == nil ? "Add photo" : "Change photo"))

            if photo != nil {
                Button("Remove photo", role: .destructive) {
                    withAnimation(.snappy) { photo = nil }
                }
                .font(.caption.weight(.semibold))
            } else {
                Text("Add photo")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Theme.green)
            }
        }
        .onChange(of: photoItem) { loadPhoto() }
    }

    private func loadPhoto() {
        guard let photoItem else { return }
        Task {
            guard let data = try? await photoItem.loadTransferable(type: Data.self),
                  let image = UIImage(data: data),
                  let jpeg = image.downscaledJPEG(maxSide: 400) else { return }
            withAnimation(.snappy) { photo = jpeg }
            self.photoItem = nil
        }
    }

    /// Antes el nombre se guardaba en un solo campo; se reparte en nombre y apellido.
    private func splitLegacyName() {
        guard firstName.isEmpty, lastName.isEmpty, !fullName.isEmpty else { return }
        let parts = UserProfile.splitName(fullName)
        firstName = parts.first
        lastName = parts.last
    }

    // MARK: - Filas

    private func label(_ title: LocalizedStringKey) -> some View {
        Text(title)
            .font(.subheadline)
            .foregroundStyle(.secondary)
            .frame(width: Self.labelWidth, alignment: .leading)
    }

    private func textRow(_ title: LocalizedStringKey, text: Binding<String>, field: Field,
                         content: UITextContentType, keyboard: UIKeyboardType = .default,
                         placeholder: LocalizedStringKey? = nil) -> some View {
        HStack(spacing: 12) {
            label(title)
            TextField(placeholder ?? title, text: text)
                .font(.subheadline)
                .textContentType(content)
                .keyboardType(keyboard)
                .textInputAutocapitalization(keyboard == .emailAddress ? .never : .words)
                .autocorrectionDisabled()
                .focused($focused, equals: field)
                .submitLabel(.next)
        }
        .padding(.horizontal, 16)
        .frame(minHeight: 50)
        .contentShape(Rectangle())
        .onTapGesture { focused = field }
    }

    /// El correo viene de la cuenta con la que se inició sesión (Apple o Google): no se edita.
    private var emailRow: some View {
        HStack(spacing: 12) {
            label("Email")
            Group {
                if email.isEmpty {
                    Text("Not shared").foregroundStyle(.tertiary)
                } else {
                    Text(verbatim: email).foregroundStyle(.primary)
                }
            }
            .font(.subheadline)
            .lineLimit(1)
            Spacer()
            Image(systemName: "lock.fill")
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .padding(.horizontal, 16)
        .frame(minHeight: 50)
        .accessibilityElement(children: .combine)
        .accessibilityHint(Text("From the account you signed in with"))
    }

    private var genderRow: some View {
        Menu {
            Picker(selection: $gender) {
                Text("Not set").tag("")
                ForEach(UserProfile.Gender.allCases) { Text($0.title).tag($0.rawValue) }
            } label: {
                EmptyView()
            }
        } label: {
            HStack(spacing: 12) {
                label("Gender")
                Group {
                    if let value = UserProfile.Gender(rawValue: gender) {
                        Text(value.title).foregroundStyle(.primary)
                    } else {
                        Text("Add gender").foregroundStyle(.tertiary)
                    }
                }
                .font(.subheadline)
                Spacer()
                Image(systemName: "chevron.up.chevron.down")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal, 16)
            .frame(minHeight: 50)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private var birthdayRow: some View {
        Button {
            focused = nil
            editsBirthday = true
        } label: {
            HStack(spacing: 12) {
                label("Birthday")
                Group {
                    if birthday > 0 {
                        Text(Date(timeIntervalSince1970: birthday), format: .dateTime.day().month(.twoDigits).year())
                            .foregroundStyle(.primary)
                    } else {
                        Text(verbatim: "DD/MM/YYYY").foregroundStyle(.tertiary)
                    }
                }
                .font(.subheadline)
                Spacer()
            }
            .padding(.horizontal, 16)
            .frame(minHeight: 50)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private var birthdaySheet: some View {
        let date = Binding(
            get: { birthday > 0 ? Date(timeIntervalSince1970: birthday) : Calendar.current.date(byAdding: .year, value: -25, to: .now)! },
            set: { birthday = $0.timeIntervalSince1970 }
        )
        return NavigationStack {
            DatePicker("Birthday", selection: date, in: ...Date.now, displayedComponents: .date)
                .datePickerStyle(.wheel)
                .labelsHidden()
                .padding(.horizontal)
                .navigationTitle("Birthday")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    if birthday > 0 {
                        ToolbarItem(placement: .cancellationAction) {
                            Button("Clear") {
                                birthday = 0
                                editsBirthday = false
                            }
                        }
                    }
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Done") {
                            birthday = date.wrappedValue.timeIntervalSince1970
                            editsBirthday = false
                        }
                    }
                }
        }
        .presentationDetents([.height(300)])
    }
}

#Preview {
    NavigationStack { PersonalInfoView() }
}
