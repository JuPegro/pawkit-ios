import PhotosUI
import SwiftUI

/// Formulario para agregar una mascota, con la misma UI del perfil: foto arriba, tarjetas con
/// etiquetas a la izquierda, chips para especie y sexo, y el botón de guardar fijo abajo.
struct AddPetView: View {
    @Environment(PetStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    @State private var name = ""
    @State private var species: Species = .dog
    @State private var breed = ""
    @State private var sex: PetSex?
    @State private var birthDate = Calendar.current.date(byAdding: .year, value: -1, to: .now)!
    @State private var hasBirthDate = false
    @State private var weight = ""
    @State private var isNeutered = false
    @State private var microchip = ""
    @State private var photoItem: PhotosPickerItem?
    @State private var photo: Data?
    @State private var editsBirthDate = false
    @FocusState private var focused: Field?

    private enum Field { case name, breed, weight, microchip }

    private static let labelWidth: CGFloat = 96
    /// Libras en EE. UU. y otros países con sistema imperial; kilos en el resto.
    private static let usesPounds = Locale.current.measurementSystem == .us

    private var trimmedName: String { name.trimmingCharacters(in: .whitespaces) }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 18) {
                    photoPicker
                        .padding(.top, 4)

                    SettingsCard {
                        textRow("Name", text: $name, field: .name, placeholder: "Pet's name")
                        SettingsDivider()
                        textRow("Breed", text: $breed, field: .breed, placeholder: "Optional")
                        SettingsDivider()
                        birthDateRow
                        SettingsDivider()
                        weightRow
                    }

                    section("Species") {
                        FlowLayout(spacing: 8) {
                            ForEach(Species.allCases) { option in
                                InterestChip(title: option.title, symbol: option.symbol, isOn: species == option) {
                                    species = option
                                }
                            }
                        }
                    }

                    section("Sex") {
                        FlowLayout(spacing: 8) {
                            ForEach(PetSex.allCases) { option in
                                InterestChip(title: option.title, isOn: sex == option) {
                                    sex = sex == option ? nil : option
                                }
                            }
                        }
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
                }
                .padding(16)
            }
            .background(Color(.systemGroupedBackground))
            .scrollDismissesKeyboard(.interactively)
            .safeAreaInset(edge: .bottom, spacing: 0) { saveBar }
            .navigationTitle("New pet")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
            .sheet(isPresented: $editsBirthDate) { birthDateSheet }
            .onChange(of: photoItem) { loadPhoto() }
        }
    }

    // MARK: - Foto

    private var photoPicker: some View {
        PhotosPicker(selection: $photoItem, matching: .images) {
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
            let side: CGFloat = 600
            let scale = min(1, side / max(image.size.width, image.size.height))
            let size = CGSize(width: image.size.width * scale, height: image.size.height * scale)
            let resized = UIGraphicsImageRenderer(size: size).image { _ in image.draw(in: CGRect(origin: .zero, size: size)) }
            withAnimation(.snappy) { photo = resized.jpegData(compressionQuality: 0.8) }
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

    // MARK: - Guardar

    private var saveBar: some View {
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
        .padding(.horizontal, 16)
        .padding(.top, 10)
        .padding(.bottom, 6)
        .background(Color(.systemGroupedBackground).opacity(0.95))
    }

    private func save() {
        let number = Double(weight.replacingOccurrences(of: ",", with: "."))
        let kilos = number.map { Self.usesPounds ? $0 * 0.453_592 : $0 }
        store.add(Pet(name: trimmedName, species: species,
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
