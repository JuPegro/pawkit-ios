import SwiftUI

/// Clínica para reservar (de ejemplo hasta tener directorio real).
struct Clinic: Identifiable, Hashable {
    let id = UUID()
    let name: String
    let address: String
    let distance: String
    var photo: String?

    static let all = [
        Clinic(name: "Pawkit Animal Hospital", address: "Av. Winston Churchill 95", distance: "1.2 km", photo: "service-checkup"),
        Clinic(name: "Greenwood Veterinary Clinic", address: "Calle El Conde 48", distance: "2.1 km", photo: "service-vaccines"),
        Clinic(name: "Happy Tails Vet Center", address: "Av. Abraham Lincoln 215", distance: "3.4 km", photo: "service-grooming"),
        Clinic(name: "City Pet Care", address: "Av. 27 de Febrero 76", distance: "4.0 km", photo: "service-daycare"),
    ]
}

/// Reservar una cita en 3 pasos dentro de una hoja (como la referencia): mascotas y motivo,
/// clínica, y fecha y hora. Al confirmar, `onOpenChat` cierra la hoja y abre el chat de la cita.
struct BookAppointmentView: View {
    var onOpenChat: (_ petName: String) -> Void = { _ in }

    enum Reason: CaseIterable, Hashable {
        case checkup, vaccination, concern

        var title: LocalizedStringResource {
            switch self {
            case .checkup: "Annual check-up"
            case .vaccination: "Vaccination"
            case .concern: "Health concern"
            }
        }

        var detail: LocalizedStringResource {
            switch self {
            case .checkup: "Routine exam and overall health"
            case .vaccination: "Vaccines and preventive care"
            case .concern: "Symptoms, illness or unusual behavior"
            }
        }

        var symbol: String {
            switch self {
            case .checkup: "cross"
            case .vaccination: "cross.case"
            case .concern: "stethoscope"
            }
        }
    }

    @Environment(PetStore.self) private var store

    @State private var step = 0
    /// Una mascota por cita.
    @State private var selectedPet: Pet.ID?
    @State private var reason: Reason?
    @State private var clinicQuery = ""
    @State private var clinic: Clinic?
    @State private var day: Date?
    @State private var time: Int?
    @State private var booked = false
    @State private var showsCalendar = false
    /// Alto del contenido del paso: la hoja mide eso (más el botón), no toda la pantalla.
    @State private var contentHeight: CGFloat = 460

    private static let hours = [8, 9, 10, 11, 13, 14, 15, 16, 17, 18, 19, 20]

    private var days: [Date] {
        let calendar = Calendar.current
        let start = calendar.startOfDay(for: .now)
        return (1...60).compactMap { calendar.date(byAdding: .day, value: $0, to: start) }
    }

    private var canContinue: Bool {
        switch step {
        case 0: selectedPet != nil && reason != nil
        case 1: clinic != nil
        default: day != nil && time != nil
        }
    }

    private var chosenPet: Pet? { store.pets.first { $0.id == selectedPet } }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                if booked {
                    confirmation
                } else {
                    header
                    Group {
                        switch step {
                        case 0: petsStep
                        case 1: clinicStep
                        default: timeStep
                        }
                    }
                    .transition(.asymmetric(insertion: .move(edge: .trailing).combined(with: .opacity),
                                            removal: .move(edge: .leading).combined(with: .opacity)))
                }
            }
            .padding(16)
            .padding(.top, 8)
            .animation(.snappy, value: step)
            .animation(.snappy, value: booked)
            .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { height in
                withAnimation(.snappy) { contentHeight = height }
            }
        }
        // Alto justo: el contenido, el botón de abajo y la agarradera.
        .presentationDetents([.height(contentHeight + (booked ? 24 : 96))])
        .scrollIndicators(.hidden)
        .background(Color(.systemGroupedBackground))
        .safeAreaInset(edge: .bottom, spacing: 0) { if !booked { bottomButton } }
        .overlay(alignment: .topLeading) {
            if step > 0, !booked {
                Button { withAnimation(.snappy) { step -= 1 } } label: {
                    Image(systemName: "chevron.left")
                        .font(.headline)
                        .foregroundStyle(.primary)
                        .frame(width: 40, height: 40)
                        .background(Color(.systemBackground), in: Circle())
                        .cardStyle(in: Circle())
                }
                .buttonStyle(.plain)
                .padding(.leading, 16)
                .padding(.top, 20)
                .accessibilityLabel(Text("Back"))
                .transition(.opacity)
            }
        }
        .onAppear {
            if selectedPet == nil { selectedPet = store.pets.first?.id }
        }
    }

    // MARK: - Encabezado

    private var header: some View {
        let (title, subtitle): (LocalizedStringResource, LocalizedStringResource) = switch step {
        case 0: ("Choose your pet", "Select who this visit is for.")
        case 1: ("Choose a clinic", "Pick where to book.")
        default: ("Pick a date and time", "Choose what works best.")
        }
        return VStack(spacing: 3) {
            Text(title)
                .font(.system(size: 22, weight: .bold, design: .rounded))
            Text(subtitle)
                .font(.footnote)
                .foregroundStyle(.secondary)
            HStack(spacing: 5) {
                ForEach(0..<3, id: \.self) { index in
                    Capsule()
                        .fill(index <= step ? Theme.green : Color(.systemGray5))
                        .frame(width: index == step ? 18 : 6, height: 6)
                }
            }
            .padding(.top, 6)
            .accessibilityElement()
            .accessibilityLabel(Text("Step \(step + 1) of 3"))
        }
        .frame(maxWidth: .infinity)
        .multilineTextAlignment(.center)
    }

    // MARK: - Paso 1

    private var petsStep: some View {
        VStack(spacing: 8) {
            // Fila que se desliza: aguanta muchas mascotas sin hacer más alta la hoja.
            ScrollView(.horizontal) {
                HStack(spacing: 8) {
                    ForEach(store.pets) { pet in
                        let isOn = selectedPet == pet.id
                        Button { withAnimation(.snappy) { selectedPet = pet.id } } label: {
                            HStack(spacing: 10) {
                                PetAvatar(pet: pet, size: 40)
                                VStack(alignment: .leading, spacing: 1) {
                                    Text(verbatim: pet.name).font(.subheadline.weight(.semibold))
                                    Group {
                                        if pet.breed.isEmpty { Text(pet.species.title) } else { Text(verbatim: pet.breed) }
                                    }
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                                    .lineLimit(1)
                                }
                                .frame(maxWidth: 96, alignment: .leading)
                            }
                            .padding(.leading, 8)
                            .padding(.trailing, 12)
                            .padding(.vertical, 8)
                            .selectableCard(isOn)
                        }
                        .buttonStyle(.plain)
                        .accessibilityAddTraits(isOn ? .isSelected : [])
                    }
                }
                .padding(.vertical, 4)
                .padding(.horizontal, 16)
            }
            .scrollIndicators(.hidden)
            .padding(.horizontal, -16)
            .padding(.bottom, 4)

            ForEach(Reason.allCases, id: \.self) { item in
                let isOn = reason == item
                Button { withAnimation(.snappy) { reason = item } } label: {
                    HStack(spacing: 12) {
                        Image(systemName: item.symbol)
                            .font(.system(size: 16))
                            .foregroundStyle(Theme.green)
                            .frame(width: 24)
                        VStack(alignment: .leading, spacing: 1) {
                            Text(item.title).font(.subheadline.weight(.semibold))
                            Text(item.detail).font(.caption2).foregroundStyle(.secondary)
                        }
                        Spacer()
                        check(isOn)
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                    .selectableCard(isOn)
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(isOn ? .isSelected : [])
            }
        }
    }

    // MARK: - Paso 2

    private var clinicStep: some View {
        let list = Clinic.all.filter {
            clinicQuery.isEmpty || $0.name.localizedCaseInsensitiveContains(clinicQuery)
                || $0.address.localizedCaseInsensitiveContains(clinicQuery)
        }
        return VStack(spacing: 10) {
            HStack(spacing: 8) {
                IconlyImage(.search, size: 18).foregroundStyle(.secondary)
                TextField("Search clinics", text: $clinicQuery).font(.subheadline)
            }
            .padding(.horizontal, 16)
            .frame(height: 46)
            .background(Color(.systemBackground), in: Capsule())
            .cardStyle(in: Capsule())
            .padding(.bottom, 4)
            ForEach(list) { item in
                let isOn = clinic == item
                Button { withAnimation(.snappy) { clinic = item } } label: {
                    HStack(spacing: 12) {
                        Group {
                            if let photo = item.photo, let image = UIImage(named: photo) {
                                Image(uiImage: image).resizable().scaledToFill()
                            } else {
                                Image(systemName: "cross.case.fill")
                                    .foregroundStyle(.white)
                                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                                    .background(Theme.green)
                            }
                        }
                        .frame(width: 40, height: 40)
                        .clipShape(Circle())
                        VStack(alignment: .leading, spacing: 2) {
                            Text(verbatim: item.name).font(.subheadline.weight(.semibold))
                            Text(verbatim: "\(item.address) · \(item.distance)")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        check(isOn)
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 9)
                    .selectableCard(isOn)
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(isOn ? .isSelected : [])
            }
        }
    }

    // MARK: - Paso 3

    private var timeStep: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Label("Select a date", systemImage: "calendar.badge.plus")
                    .font(.subheadline.weight(.semibold))
                Spacer()
                // El mes sigue a la fecha elegida; al tocarlo se abre el calendario completo.
                Button { withAnimation(.snappy) { showsCalendar.toggle() } } label: {
                    HStack(spacing: 4) {
                        Text(day ?? days.first ?? .now, format: .dateTime.month(.wide).year())
                        Image(systemName: showsCalendar ? "chevron.up" : "calendar")
                            .font(.caption.weight(.semibold))
                    }
                    .font(.footnote.weight(.medium))
                    .foregroundStyle(Theme.greenDark)
                }
                .buttonStyle(.plain)
            }
            if showsCalendar {
                DatePicker("Date", selection: Binding(get: { day ?? days[0] }, set: { date in
                    withAnimation(.snappy) {
                        day = Calendar.current.startOfDay(for: date)
                        time = nil
                        showsCalendar = false
                    }
                }), in: days[0]...(days.last ?? days[0]), displayedComponents: .date)
                    .datePickerStyle(.graphical)
                    .tint(Theme.green)
                    .labelsHidden()
                    .padding(8)
                    .background(Color(.systemBackground), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                    .transition(.opacity.combined(with: .move(edge: .top)))
            } else {
                ScrollViewReader { proxy in
                    ScrollView(.horizontal) {
                        HStack(spacing: 8) {
                            ForEach(days, id: \.self) { date in
                                dayTile(date).id(date)
                            }
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 4)
                    }
                    .scrollIndicators(.hidden)
                    .padding(.horizontal, -16)
                    .onAppear { if let day { proxy.scrollTo(day, anchor: .center) } }
                }
            }
            Label("Select a time", systemImage: "clock")
                .font(.subheadline.weight(.semibold))
                .padding(.top, 8)
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 4), spacing: 8) {
                ForEach(Self.hours, id: \.self) { hour in
                    let taken = isTaken(hour)
                    let isOn = time == hour
                    Button { withAnimation(.snappy) { time = hour } } label: {
                        Text(slotDate(hour), format: .dateTime.hour().minute())
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(isOn ? .white : (taken ? Color(.tertiaryLabel) : .primary))
                            .frame(maxWidth: .infinity, minHeight: 42)
                            .background(isOn ? AnyShapeStyle(Theme.green)
                                        : AnyShapeStyle(taken ? Color(.systemGray6) : Color(.systemBackground)),
                                        in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .strokeBorder(taken || isOn ? .clear : Color(.systemGray4).opacity(0.7), lineWidth: 1))
                    }
                    .buttonStyle(.plain)
                    .disabled(taken || day == nil)
                    .opacity(day == nil ? 0.5 : 1)
                }
            }
        }
    }

    private func dayTile(_ date: Date) -> some View {
        let isOn = day == date
        return Button { withAnimation(.snappy) { day = date; time = nil } } label: {
            VStack(spacing: 4) {
                Text(date, format: .dateTime.weekday(.abbreviated))
                    .font(.caption)
                    .foregroundStyle(isOn ? .white.opacity(0.85) : .secondary)
                Text(date, format: .dateTime.day())
                    .font(.headline)
                    .foregroundStyle(isOn ? .white : .primary)
            }
            .frame(width: 50, height: 62)
            .background(isOn ? AnyShapeStyle(Theme.green) : AnyShapeStyle(Color(.systemBackground)),
                        in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .cardStyle(in: RoundedRectangle(cornerRadius: 16, style: .continuous),
                       border: isOn ? .clear : Color(.systemGray4).opacity(0.7))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(date, format: .dateTime.weekday(.wide).day().month(.wide)))
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }

    /// Algunos horarios ocupados, distintos según el día (de ejemplo).
    private func isTaken(_ hour: Int) -> Bool {
        guard let day else { return false }
        let seed = Calendar.current.component(.day, from: day)
        return (hour + seed) % 4 == 0 || hour >= 19 && seed.isMultiple(of: 2)
    }

    private func slotDate(_ hour: Int) -> Date {
        Calendar.current.date(bySettingHour: hour, minute: 0, second: 0, of: day ?? .now) ?? .now
    }

    // MARK: - Confirmación

    private var confirmation: some View {
        VStack(spacing: 18) {
            Image(systemName: "checkmark")
                .font(.system(size: 34, weight: .bold))
                .foregroundStyle(.white)
                .frame(width: 84, height: 84)
                .background(Theme.green, in: Circle())
                .padding(.top, 40)
            Text("You're booked!")
                .font(.system(size: 26, weight: .bold, design: .rounded))
            VStack(spacing: 0) {
                summaryRow("Pet", Text(verbatim: chosenPet?.name ?? ""))
                SettingsDivider()
                summaryRow("Reason", reason.map { Text($0.title) } ?? Text(verbatim: ""))
                SettingsDivider()
                summaryRow("Clinic", Text(verbatim: clinic?.name ?? ""))
                SettingsDivider()
                summaryRow("When", Text(slotDate(time ?? 9), format: .dateTime.weekday(.wide).day().month(.abbreviated).hour().minute()))
            }
            .background(Color(.systemBackground))
            .cardStyle(cornerRadius: 20)
            if let pet = chosenPet {
                Button { onOpenChat(pet.name) } label: {
                    Text("Open appointment chat")
                        .font(.headline)
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity, minHeight: 52)
                        .background(Theme.green, in: Capsule())
                }
                .buttonStyle(.plain)
            }
        }
        .transition(.scale(scale: 0.95).combined(with: .opacity))
    }

    private func summaryRow(_ label: LocalizedStringKey, _ value: Text) -> some View {
        HStack {
            Text(label).font(.subheadline).foregroundStyle(.secondary)
            Spacer(minLength: 12)
            value.font(.subheadline.weight(.semibold)).multilineTextAlignment(.trailing)
        }
        .padding(.horizontal, 16)
        .frame(minHeight: 48)
    }

    // MARK: - Piezas

    private func check(_ isOn: Bool) -> some View {
        Image(systemName: isOn ? "checkmark.circle.fill" : "circle")
            .font(.body)
            .foregroundStyle(isOn ? Theme.green : Color(.systemGray3))
    }

    private var bottomButton: some View {
        Button {
            if step < 2 {
                withAnimation(.snappy) { step += 1 }
            } else {
                SoftChime.shared.play(.success)
                withAnimation(.snappy) { booked = true }
            }
        } label: {
            Text(step < 2 ? "Continue" : "Confirm now")
                .font(.headline)
                .foregroundStyle(canContinue ? .white : Color.secondary)
                .frame(maxWidth: .infinity, minHeight: 48)
                .background(canContinue ? AnyShapeStyle(Theme.green) : AnyShapeStyle(Color(.systemGray5)), in: Capsule())
        }
        .buttonStyle(.plain)
        .disabled(!canContinue)
        .sensoryFeedback(.success, trigger: booked)
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(Color(.systemGroupedBackground).opacity(0.96))
    }
}

private extension View {
    /// Tarjeta blanca que se marca en verde claro con borde verde al elegirla.
    func selectableCard(_ isOn: Bool) -> some View {
        background(isOn ? Theme.greenLight : Color(.systemBackground),
                   in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .cardStyle(in: RoundedRectangle(cornerRadius: 18, style: .continuous),
                       border: isOn ? Theme.green : Color(.systemGray4).opacity(0.7),
                       borderWidth: isOn ? 1.5 : 1)
            .contentShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
    }
}
