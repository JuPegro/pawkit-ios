import PhotosUI
import SwiftUI

/// Página para agregar una mascota, como Información personal: foto arriba, tarjetas con
/// etiquetas a la izquierda, chips para especie y sexo, y el botón de guardar al final. Se abre
/// por navegación.
struct AddPetView: View {
    @Environment(PetStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    /// Con una mascota, el formulario la edita (llega lleno y guarda los cambios).
    private let editingID: Pet.ID?
    @State private var loaded = false
    @State private var confirmsDelete = false

    init(editing id: Pet.ID? = nil) {
        editingID = id
    }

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
    @State private var media: [PetMedia] = []
    @State private var libraryItems: [PhotosPickerItem] = []
    @State private var importing = false
    @State private var showsCamera = false
    @State private var showsLibrary = false
    @State private var editsBirthDate = false
    @FocusState private var focused: Field?

    private enum Field { case name, otherSpecies, breed, weight, microchip }

    private static let labelWidth: CGFloat = 96
    /// Libras en EE. UU. y otros países con sistema imperial; kilos en el resto.
    private static let usesPounds = Locale.current.measurementSystem == .us

    private var trimmedName: String { name.trimmingCharacters(in: .whitespaces) }
    /// Nombre y al menos una foto o video.
    private var canSave: Bool { !trimmedName.isEmpty && !media.isEmpty }

    var body: some View {
        ScrollView {
            VStack(spacing: 18) {
                mediaSection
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
                deleteButton
            }
            .padding(16)
        }
        .background(Color(.systemGroupedBackground))
        .scrollDismissesKeyboard(.interactively)
        .reservesTabBarSpace()
        .navigationTitle(editingID == nil ? "New pet" : "Edit pet")
        .onAppear(perform: loadForEditing)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.visible, for: .navigationBar)
        // El visor ocupa toda la pantalla, como una página más (no es un modal).
        .navigationDestination(isPresented: $showsCamera) {
            PetCameraView(remaining: PetMedia.maxCount - media.count) { new in
                withAnimation(.snappy) { media.append(contentsOf: new.prefix(PetMedia.maxCount - media.count)) }
            }
        }
        .sheet(isPresented: $editsBirthDate) { birthDateSheet }
    }

    // MARK: - Foto

    /// De 1 a 10 fotos o videos en miniaturas, como la tira de la tarjeta de la mascota. El
    /// primero es la portada; el mosaico "+" abre el visor o la galería.
    private var mediaSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                Text("Photos & videos")
                    .font(.headline)
                Spacer()
                Text(verbatim: "\(media.count)/\(PetMedia.maxCount)")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            ScrollView(.horizontal) {
                HStack(spacing: 10) {
                    ForEach(Array(media.enumerated()), id: \.element.id) { index, item in
                        mediaTile(item, isCover: index == 0)
                    }
                    if media.count < PetMedia.maxCount { addTile }
                }
                .padding(.vertical, 4)
            }
            .scrollClipDisabled()
            Text("Add 1 to 10 photos or videos. The first one is the cover.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .onChange(of: libraryItems) { loadFromLibrary() }
    }

    private static let tileSize: CGFloat = 96
    private static let tileShape = RoundedRectangle(cornerRadius: 20, style: .continuous)

    private func mediaTile(_ item: PetMedia, isCover: Bool) -> some View {
        Color.clear
            .frame(width: Self.tileSize, height: Self.tileSize)
            .overlay {
                if let image = UIImage(data: item.image) {
                    Image(uiImage: image).resizable().scaledToFill().allowsHitTesting(false)
                }
            }
            .overlay {
                if item.kind == .video {
                    Image(systemName: "play.fill")
                        .font(.footnote)
                        .foregroundStyle(.white)
                        .frame(width: 30, height: 30)
                        .background(.black.opacity(0.4), in: Circle())
                }
            }
            .overlay(alignment: .bottomLeading) {
                if isCover {
                    Text("Cover")
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 3)
                        .background(Theme.green, in: Capsule())
                        .padding(6)
                }
            }
            .clipShape(Self.tileShape)
            .overlay(Self.tileShape.strokeBorder(.white.opacity(0.7), lineWidth: 1))
            .cardStyle(in: Self.tileShape)
            .overlay(alignment: .topTrailing) {
                Button {
                    item.deleteFile()
                    withAnimation(.snappy) { media.removeAll { $0.id == item.id } }
                } label: {
                    Image(systemName: "xmark")
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(.white)
                        .frame(width: 22, height: 22)
                        .background(.black.opacity(0.55), in: Circle())
                }
                .buttonStyle(.plain)
                .padding(6)
                .accessibilityLabel(Text("Remove"))
            }
            .accessibilityElement(children: .contain)
            .accessibilityLabel(Text(item.kind == .video ? "Video" : "Photo"))
    }

    private var addTile: some View {
        Menu {
            Button("Take photo or video", systemImage: "camera") { showsCamera = true }
            // Un PhotosPicker dentro de un Menu no llega a abrirse al cerrarse el menú: el botón
            // solo activa el selector, que se presenta desde fuera del menú.
            Button("Choose from library", systemImage: "photo.on.rectangle") { showsLibrary = true }
        } label: {
            VStack(spacing: 6) {
                if importing {
                    ProgressView()
                } else {
                    Image(systemName: "plus")
                        .font(.title3.weight(.semibold))
                    Text("Add")
                        .font(.caption.weight(.semibold))
                }
            }
            .foregroundStyle(Theme.green)
            .frame(width: Self.tileSize, height: Self.tileSize)
            .background(Theme.greenLight.opacity(0.6), in: Self.tileShape)
            .overlay(Self.tileShape.strokeBorder(Theme.green.opacity(0.5), style: StrokeStyle(lineWidth: 1.5, dash: [5, 4])))
            .contentShape(Self.tileShape)
        }
        .buttonStyle(.plain)
        .disabled(importing)
        .photosPicker(isPresented: $showsLibrary, selection: $libraryItems,
                      maxSelectionCount: PetMedia.maxCount - media.count,
                      matching: .any(of: [.images, .videos]))
    }

    private func loadFromLibrary() {
        let items = libraryItems
        guard !items.isEmpty else { return }
        importing = true
        Task {
            for item in items where media.count < PetMedia.maxCount {
                if item.supportedContentTypes.contains(where: { $0.conforms(to: .movie) }) {
                    if let movie = try? await item.loadTransferable(type: PickedMovie.self),
                       let video = await PetMedia.video(from: movie.url) {
                        withAnimation(.snappy) { media.append(video) }
                    }
                } else if let data = try? await item.loadTransferable(type: Data.self),
                          let jpeg = UIImage(data: data)?.downscaledJPEG() {
                    withAnimation(.snappy) { media.append(.photo(jpeg)) }
                }
            }
            importing = false
            libraryItems = []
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
            Text(editingID == nil ? "Save pet" : "Save changes")
                .font(.headline)
                .foregroundStyle(canSave ? .white : Color.secondary)
                .frame(maxWidth: .infinity, minHeight: 50)
                .background(canSave ? AnyShapeStyle(Theme.green) : AnyShapeStyle(Color(.systemGray5)),
                            in: Capsule())
        }
        .buttonStyle(.plain)
        .disabled(!canSave)
    }

    /// Solo al editar: eliminar la mascota, con confirmación anclada al botón.
    @ViewBuilder private var deleteButton: some View {
        if editingID != nil {
            Button { confirmsDelete = true } label: {
                Text("Delete pet")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.red)
                    .frame(maxWidth: .infinity, minHeight: 44)
            }
            .buttonStyle(.plain)
            .confirmationDialog("Delete \(name)?", isPresented: $confirmsDelete, titleVisibility: .visible) {
                Button("Delete pet", role: .destructive, action: delete)
            } message: {
                Text("This can't be undone.")
            }
        }
    }

    private func save() {
        let number = Double(weight.replacingOccurrences(of: ",", with: "."))
        let kilos = number.map { Self.usesPounds ? $0 * 0.453_592 : $0 }
        let pet = Pet(id: editingID ?? UUID(), name: trimmedName, species: species,
                      otherSpecies: species == .other ? otherSpecies.trimmingCharacters(in: .whitespaces) : "",
                      breed: breed.trimmingCharacters(in: .whitespaces),
                      birthDate: hasBirthDate ? birthDate : .now,
                      sex: sex, weightKg: kilos, isNeutered: isNeutered,
                      microchip: microchip.trimmingCharacters(in: .whitespaces), media: media)
        if editingID == nil { store.add(pet) } else { store.update(pet) }
        dismiss()
    }

    /// Llena el formulario con la mascota que se edita (una sola vez).
    private func loadForEditing() {
        guard !loaded, let editingID, let pet = store.pets.first(where: { $0.id == editingID }) else { return }
        loaded = true
        name = pet.name
        species = pet.species
        otherSpecies = pet.otherSpecies
        breed = pet.breed
        sex = pet.sex
        birthDate = pet.birthDate
        hasBirthDate = true
        if let kilos = pet.weightKg {
            let value = Self.usesPounds ? kilos / 0.453_592 : kilos
            weight = value.formatted(.number.precision(.fractionLength(0...1)))
        }
        isNeutered = pet.isNeutered
        microchip = pet.microchip
        media = pet.media
    }

    private func delete() {
        guard let editingID, let pet = store.pets.first(where: { $0.id == editingID }) else { return }
        pet.media.forEach { $0.deleteFile() }
        store.remove(pet)
        // Fuera del formulario y de la ficha, que ya no existe.
        dismiss()
    }
}

#Preview {
    AddPetView()
        .environment(PetStore())
}
