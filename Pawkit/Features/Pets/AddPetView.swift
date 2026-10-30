import PhotosUI
import SwiftUI

/// Página para agregar una mascota, como Información personal: foto arriba, tarjetas con
/// etiquetas a la izquierda, chips para especie y sexo, y el botón de guardar al final. Se abre
/// por navegación.
struct AddPetView: View {
    @Environment(PetStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    @State private var name = ""
    @State private var species: Species = .dog
    @State private var otherSpecies = ""
    @State private var breed = ""
    @State private var sex: PetSex?
    @State private var birthDate = Calendar.current.date(byAdding: .year, value: -1, to: .now)!
    @State private var hasBirthDate = false
    @State private var weight = ""
    @State private var isNeutered = false
    @State private var microchip = ""
    @State private var photoItem: PhotosPickerItem?
    @State private var photo: Data?
    @State private var showsCamera = false
    @State private var editsBirthDate = false
    @FocusState private var focused: Field?

    private enum Field { case name, otherSpecies, breed, weight, microchip }

    private static let labelWidth: CGFloat = 96
    /// Libras en EE. UU. y otros países con sistema imperial; kilos en el resto.
    private static let usesPounds = Locale.current.measurementSystem == .us

    private var trimmedName: String { name.trimmingCharacters(in: .whitespaces) }

    var body: some View {
        ScrollView {
            VStack(spacing: 18) {
                photoPicker
                    .padding(.top, 4)

                SettingsCard {
                    textRow("Name", text: $name, field: .name, placeholder: "Pet's name")
                    SettingsDivider()
                    selectRow("Species", value: Text(species.title)) {
                        Picker(selection: $species) {
                            ForEach(Species.allCases) { option in
                                Label { Text(option.title) } icon: { Image(systemName: option.symbol) }
                                    .tag(option)
                            }
                        } label: { EmptyView() }
                    }
                    // Con "Otro", se escribe cuál.
                    if species == .other {
                        SettingsDivider()
                        textRow("Which one", text: $otherSpecies, field: .otherSpecies,
                                placeholder: "Rabbit, hamster, turtle…")
                    }
                    SettingsDivider()
                    textRow("Breed", text: $breed, field: .breed, placeholder: "Optional")
                    SettingsDivider()
                    selectRow("Sex", value: sex.map { Text($0.title) }) {
                        Picker(selection: $sex) {
                            Text("Not set").tag(PetSex?.none)
                            ForEach(PetSex.allCases) { Text($0.title).tag(Optional($0)) }
                        } label: { EmptyView() }
                    }
                    SettingsDivider()
                    birthDateRow
                    SettingsDivider()
                    weightRow
                }

                VStack(alignment: .leading, spacing: 10) {
                    Text("Health")
                        .font(.headline)
                    SettingsCard {
                        SettingsToggle(label: SettingsLabel(title: "Spayed or neutered", symbol: "cross.case.fill"),
                                       isOn: $isNeutered)
                        SettingsDivider()
                        textRow("Microchip", text: $microchip, field: .microchip, placeholder: "Optional",
                                keyboard: .numbersAndPunctuation)
                    }
                    SettingsNote("Your vet can add the rest of their records after the first visit.")
                }

                saveButton
                    .padding(.top, 8)
            }
            .padding(16)
        }
        .background(Color(.systemGroupedBackground))
        .scrollDismissesKeyboard(.interactively)
        .reservesTabBarSpace()
        .navigationTitle("New pet")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.visible, for: .navigationBar)
        .onChange(of: photoItem) { loadPhoto() }
        // El visor ocupa toda la pantalla, como una página más (no es un modal).
        .navigationDestination(isPresented: $showsCamera) {
            PetCameraView { data in withAnimation(.snappy) { photo = data } }
        }
        .sheet(isPresented: $editsBirthDate) { birthDateSheet }
    }

    // MARK: - Foto

    /// Al tocar la foto: tomarla con el visor, elegirla de la galería o quitarla.
    private var photoPicker: some View {
        Menu {
            Button("Take photo", systemImage: "camera") { showsCamera = true }
            PhotosPicker(selection: $photoItem, matching: .images) {
                Label("Choose from library", systemImage: "photo.on.rectangle")
            }
            if photo != nil {
                Button("Remove photo", systemImage: "trash", role: .destructive) {
                    withAnimation(.snappy) { photo = nil }
                }
            }
        } label: {
            ZStack {
                if let photo, let image = UIImage(data: photo) {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFill()
                        .allowsHitTesting(false)
                } else {
                    Circle()
                        .fill(Theme.greenLight)
                    Image(systemName: species.symbol)
                        .font(.system(size: 34))
                        .foregroundStyle(Theme.green)
                }
            }
            .frame(width: 104, height: 104)
            .clipShape(Circle())
            .cardStyle(in: Circle(), border: .white, borderWidth: 3)
            .overlay(alignment: .bottomTrailing) {
                IconlyImage(.camera, style: .bold, size: 16)
                    .foregroundStyle(.white)
                    .frame(width: 32, height: 32)
                    .background(Theme.green, in: Circle())
                    .overlay(Circle().strokeBorder(.white, lineWidth: 2))
            }
            .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(photo == nil ? "Add photo" : "Change photo"))
        .frame(maxWidth: .infinity)
        .overlay(alignment: .bottom) {
            Text(photo == nil ? "Add photo" : "Change photo")
                .font(.caption.weight(.semibold))
                .foregroundStyle(Theme.green)
                .offset(y: 22)
        }
        .padding(.bottom, 20)
    }

    /// Reduce la foto para no guardar imágenes enormes.
    private func loadPhoto() {
        guard let photoItem else { return }
        Task {
            guard let data = try? await photoItem.loadTransferable(type: Data.self),
                  let image = UIImage(data: data) else { return }
            withAnimation(.snappy) { photo = image.downscaledJPEG() }
        }
    }

    // MARK: - Filas

    private func section<Content: View>(_ title: LocalizedStringKey, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(.headline)
            content()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func label(_ title: LocalizedStringKey) -> some View {
        Text(title)
            .font(.subheadline)
            .foregroundStyle(.secondary)
            .frame(width: Self.labelWidth, alignment: .leading)
    }

    private func textRow(_ title: LocalizedStringKey, text: Binding<String>, field: Field,
                         placeholder: LocalizedStringKey, keyboard: UIKeyboardType = .default) -> some View {
        HStack(spacing: 12) {
            label(title)
            TextField(placeholder, text: text)
                .font(.subheadline)
                .keyboardType(keyboard)
                .textInputAutocapitalization(.words)
                .autocorrectionDisabled()
                .focused($focused, equals: field)
        }
        .padding(.horizontal, 16)
        .frame(minHeight: 50)
        .contentShape(Rectangle())
        .onTapGesture { focused = field }
    }

    /// Como en Información personal: al tocarla se abre la ruedita de fecha con Listo y Borrar.
    /// Fila tipo Género del perfil: el valor junto a la etiqueta y un menú para elegir.
    /// Sin animaciones al cambiar: en iOS 26 el menú se transforma desde la fila y, si la fila
    /// anima a la vez, desaparece y vuelve con un salto.
    private func selectRow<Options: View>(_ title: LocalizedStringKey, value: Text?,
                                          @ViewBuilder options: () -> Options) -> some View {
        Menu {
            options()
        } label: {
            HStack(spacing: 12) {
                label(title)
                Group {
                    if let value {
                        value.foregroundStyle(.primary)
                    } else {
                        Text("Select").foregroundStyle(.tertiary)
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
            .transaction { $0.animation = nil }
        }
        .buttonStyle(.plain)
    }

    private var birthDateRow: some View {
        Button {
            focused = nil
            editsBirthDate = true
        } label: {
            HStack(spacing: 12) {
                label("Birth date")
                Group {
                    if hasBirthDate {
                        Text("\(birthDate, format: .dateTime.day().month(.abbreviated).year()) · \(ageText)")
                            .foregroundStyle(.primary)
                    } else {
                        Text("Add date").foregroundStyle(.tertiary)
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

    private var birthDateSheet: some View {
        NavigationStack {
            DatePicker("Birth date", selection: $birthDate, in: ...Date.now, displayedComponents: .date)
                .datePickerStyle(.wheel)
                .labelsHidden()
                .padding(.horizontal)
                .navigationTitle("Birth date")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    if hasBirthDate {
                        ToolbarItem(placement: .cancellationAction) {
                            Button("Clear") {
                                hasBirthDate = false
                                editsBirthDate = false
                            }
                        }
                    }
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Done") {
                            hasBirthDate = true
                            editsBirthDate = false
                        }
                    }
                }
        }
        .presentationDetents([.height(300)])
    }

    private var ageText: Text {
        let months = Calendar.current.dateComponents([.month], from: birthDate, to: .now).month ?? 0
        return months < 12 ? Text("\(months) months") : Text("\(months / 12) years")
    }

    private var weightRow: some View {
        HStack(spacing: 12) {
            label("Weight")
            TextField("Optional", text: $weight)
                .font(.subheadline)
                .keyboardType(.decimalPad)
                .focused($focused, equals: .weight)
            Text(verbatim: Self.usesPounds ? "lb" : "kg")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .padding(.horizontal, 16)
        .frame(minHeight: 50)
        .contentShape(Rectangle())
        .onTapGesture { focused = .weight }
    }

    // MARK: - Guardar

    /// Al final del formulario, no flotando.
    private var saveButton: some View {
        Button(action: save) {
            Text("Save pet")
                .font(.headline)
                .foregroundStyle(trimmedName.isEmpty ? Color.secondary : .white)
                .frame(maxWidth: .infinity, minHeight: 50)
                .background(trimmedName.isEmpty ? AnyShapeStyle(Color(.systemGray5)) : AnyShapeStyle(Theme.green),
                            in: Capsule())
        }
        .buttonStyle(.plain)
        .disabled(trimmedName.isEmpty)
    }

    private func save() {
        let number = Double(weight.replacingOccurrences(of: ",", with: "."))
        let kilos = number.map { Self.usesPounds ? $0 * 0.453_592 : $0 }
        store.add(Pet(name: trimmedName, species: species,
                      otherSpecies: species == .other ? otherSpecies.trimmingCharacters(in: .whitespaces) : "",
                      breed: breed.trimmingCharacters(in: .whitespaces),
                      birthDate: hasBirthDate ? birthDate : .now,
                      sex: sex, weightKg: kilos, isNeutered: isNeutered,
                      microchip: microchip.trimmingCharacters(in: .whitespaces), photo: photo))
        dismiss()
    }
}

#Preview {
    AddPetView()
        .environment(PetStore())
}
