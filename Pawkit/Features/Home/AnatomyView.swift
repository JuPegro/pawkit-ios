import SwiftUI

struct AnatomyView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(PetStore.self) private var pets
    @State private var assessments = AnatomyAssessmentStore()
    @AppStorage("anatomySelectedPatient") private var patientID = AnatomyPatient.practice.id
    @State private var selectedView: DogIllustrationView = .front
    @State private var selectedRegion: AnatomyRegion = .abdomen
    @State private var selectedLaterality: AnatomyLaterality = .unspecified
    @State private var draft: AnatomyAssessment?
    @State private var historyRegion: AnatomyRegion?
    @State private var showsAddPet = false

    private var patients: [AnatomyPatient] {
        var all = Dictionary(uniqueKeysWithValues: assessments.savedPatients.map { ($0.id, $0) })
        for pet in pets.pets where pet.species == .dog { all[pet.id.uuidString] = AnatomyPatient(pet: pet) }
        return [.practice] + all.values.sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
    }
    private var patient: AnatomyPatient { patients.first { $0.id == patientID } ?? .practice }
    private var latest: AnatomyAssessment? {
        assessments.latest(patientID: patient.id, region: selectedRegion,
                           laterality: selectedLaterality == .unspecified ? nil : selectedLaterality)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 18) {
                    patientSelector
                    if assessments.hasLoadError {
                        Label("Saved assessments are unavailable. New saves are disabled to protect existing data.", systemImage: "exclamationmark.triangle")
                            .font(.footnote).foregroundStyle(.orange)
                    }
                    AnatomyCanvas(view: selectedView, selectedRegion: selectedRegion, selectedLaterality: selectedLaterality,
                                  assessments: assessments, patient: patient) { selectRegion($0, laterality: $1) }
                        .frame(height: selectedView == .left ? 300 : 420)
                        .background(.white)
                        .cardStyle(cornerRadius: 28)

                    viewSelector
                    regionSelector
                    assessmentCard
                    Label("Tap the body to select a region. Records are entered manually.", systemImage: "hand.tap")
                        .font(.caption).foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .padding(.horizontal, 18)
                .padding(.top, 12)
                .padding(.bottom, 28)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Body Analysis")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button { dismiss() } label: { Image(systemName: "arrow.left").frame(width: 44, height: 44) }
                        .accessibilityLabel("Back")
                }
            }
            .sheet(item: $draft) { value in
                AnatomyAssessmentEditor(draft: value) { try assessments.save($0) }
            }
            .sheet(item: $historyRegion) { region in
                AnatomyHistoryView(patient: patient, region: region,
                    records: assessments.history(patientID: patient.id, region: region))
            }
            .sheet(isPresented: $showsAddPet) { NavigationStack { AddPetView() } }
        }
        .tint(Theme.green)
        .preferredColorScheme(.light)
        .sensoryFeedback(.selection, trigger: selectedRegion)
        .onChange(of: selectedView) {
            if selectedView.zone(for: selectedRegion) == nil {
                selectedRegion = selectedView.defaultRegion
                selectedLaterality = .unspecified
            }
        }
        .onChange(of: pets.pets) { old, new in
            if let added = new.first(where: { candidate in
                candidate.species == .dog && !old.contains(where: { $0.id == candidate.id })
            }) { patientID = added.id.uuidString }
        }
    }

    private var patientSelector: some View {
        HStack(alignment: .center, spacing: 12) {
            Image(systemName: patient.isPractice ? "pencil.and.outline" : "pawprint.fill")
                .foregroundStyle(Theme.green)
                .frame(width: 42, height: 42)
                .background(Theme.greenLight, in: Circle())
            VStack(alignment: .leading, spacing: 3) {
                Text(patient.isPractice ? String(localized: "Practice record") : patient.name)
                    .font(.headline)
                Text(patient.isPractice ? LocalizedStringKey("Not linked to a pet") : LocalizedStringKey("Notes saved on this device"))
                    .font(.caption).foregroundStyle(.secondary)
            }
            Spacer(minLength: 4)
            Menu {
                ForEach(patients) { option in
                    Button { patientID = option.id } label: {
                        if option.id == patient.id {
                            Label(option.isPractice ? String(localized: "Practice record") : option.name,
                                  systemImage: "checkmark")
                        } else {
                            Text(option.isPractice ? String(localized: "Practice record") : option.name)
                        }
                    }
                }
                Divider()
                Button("Add pet", systemImage: "plus") { showsAddPet = true }
            } label: {
                Image(systemName: "chevron.up.chevron.down")
                    .font(.subheadline.weight(.semibold))
                    .frame(width: 44, height: 44)
                    .background(.white)
                    .cardStyle(in: Circle())
            }
            .accessibilityLabel("Choose patient")
        }
    }

    private var viewSelector: some View {
        HStack(spacing: 10) {
            ForEach(DogIllustrationView.allCases) { view in
                Button { selectedView = view } label: {
                    VStack(spacing: 4) {
                        Image(decorative: view.assetName).resizable().scaledToFit().frame(height: 60)
                        Text(view.title).font(.caption.weight(.medium))
                    }
                    .foregroundStyle(view == selectedView ? Theme.green : Color.secondary)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                    .background(.white)
                    .cardStyle(in: RoundedRectangle(cornerRadius: 18, style: .continuous),
                               border: view == selectedView ? Theme.green : Color(.separator).opacity(0.35),
                               borderWidth: view == selectedView ? 1.5 : 1)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Text(view.title))
                .accessibilityAddTraits(view == selectedView ? .isSelected : [])
            }
        }
    }

    private var regionSelector: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(AnatomyRegion.allCases) { region in
                    Button { selectRegion(region) } label: {
                        Text(region.title).font(.caption.weight(.medium))
                            .padding(.horizontal, 14).frame(minHeight: 44)
                            .foregroundStyle(region == selectedRegion ? Color.white : Color.primary)
                            .background(region == selectedRegion ? Theme.green : Color.white)
                            .cardStyle(in: Capsule())
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(region == selectedRegion ? .isSelected : [])
                }
            }
        }
    }

    private var assessmentCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Selected region").font(.caption).foregroundStyle(.secondary)
                    Text(selectedRegion.title).font(.title2.bold())
                    if selectedLaterality != .unspecified {
                        Text(selectedLaterality.title).font(.caption).foregroundStyle(.secondary)
                    }
                }
                Spacer()
                AnatomyStatusBadge(status: latest?.status ?? .notAssessed)
            }
            if let latest {
                HStack {
                    Text(latest.laterality.title)
                    Spacer()
                    Text(latest.updatedAt, format: .dateTime.day().month(.abbreviated).year())
                }
                .font(.caption).foregroundStyle(.secondary)
                if !latest.finding.isEmpty { Text(latest.finding).font(.subheadline).textSelection(.enabled) }
                if !latest.clinicalImpression.isEmpty {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Recorded clinical impression").font(.caption).foregroundStyle(.secondary)
                        Text(latest.clinicalImpression).font(.subheadline.weight(.medium)).textSelection(.enabled)
                    }
                }
                if !latest.plan.isEmpty {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Plan / follow-up").font(.caption).foregroundStyle(.secondary)
                        Text(latest.plan).font(.subheadline).textSelection(.enabled)
                    }
                }
            } else {
                Text("No assessment recorded for this region.")
                    .font(.subheadline).foregroundStyle(.secondary)
            }
            Button {
                var value = latest ?? AnatomyAssessment(patient: patient, region: selectedRegion)
                value.patient = patient
                if selectedLaterality != .unspecified { value.laterality = selectedLaterality }
                draft = value
            } label: {
                Label(latest == nil ? LocalizedStringKey("Assess region") : LocalizedStringKey("Edit assessment"), systemImage: "square.and.pencil")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity, minHeight: 46)
                    .background(Theme.green, in: Capsule())
            }
            .buttonStyle(.plain)
            .disabled(assessments.hasLoadError)
            if latest != nil {
                Button { historyRegion = selectedRegion } label: {
                    Label("Assessment history", systemImage: "clock.arrow.circlepath")
                        .font(.subheadline).frame(maxWidth: .infinity, minHeight: 44)
                }
            }
        }
        .padding(20)
        .background(.white)
        .cardStyle(cornerRadius: 24)
    }

    private func selectRegion(_ region: AnatomyRegion, laterality: AnatomyLaterality = .unspecified) {
        if selectedView.zone(for: region) == nil { selectedView = region == .back ? .back : .left }
        selectedRegion = region
        selectedLaterality = laterality
    }
}

struct AnatomyCanvas: View {
    let view: DogIllustrationView
    let selectedRegion: AnatomyRegion
    var selectedLaterality: AnatomyLaterality = .unspecified
    let assessments: AnatomyAssessmentStore
    let patient: AnatomyPatient
    let onSelect: (AnatomyRegion, AnatomyLaterality) -> Void

    var body: some View {
        GeometryReader { proxy in
            let rect = DogIllustrationView.fittedRect(in: proxy.size, aspectRatio: view.aspectRatio)
            ZStack(alignment: .topLeading) {
                Image(decorative: view.assetName).resizable().scaledToFit()
                    .frame(width: rect.width, height: rect.height)
                    .position(x: rect.midX, y: rect.midY)

                ZStack {
                    ForEach(view.targets) { target in
                        let zone = target.zone
                        let status = assessments.latest(patientID: patient.id, region: zone.region,
                            laterality: target.laterality == .unspecified ? nil : target.laterality)?.status ?? .notAssessed
                        let selected = zone.region == selectedRegion && (selectedLaterality == .unspecified || selectedLaterality == target.laterality)
                        if selected || status != .notAssessed {
                            // Degradado de la marca teñido por debajo del sombreado (multiply) y
                            // recortado a la propia región: el desenfoque no se sale del borde.
                            AnatomyZoneShape(zone: zone)
                                .fill(selected
                                      ? LinearGradient(colors: PawkitGradientBackground.greens,
                                                       startPoint: .topLeading, endPoint: .bottomTrailing)
                                      : LinearGradient(colors: [status.color.opacity(0.18), status.color.opacity(0.34)],
                                                       startPoint: .topLeading, endPoint: .bottomTrailing))
                                .blur(radius: 6)
                                .mask(AnatomyZoneShape(zone: zone))
                                .blendMode(.multiply)
                        }
                    }
                }
                .frame(width: rect.width, height: rect.height)
                .mask(Image(decorative: view.assetName).resizable().scaledToFit())
                .position(x: rect.midX, y: rect.midY)
                .allowsHitTesting(false)

                ForEach(view.targets) { target in
                    let zone = target.zone
                    Button { onSelect(zone.region, target.laterality) } label: {
                        AnatomyZoneShape(zone: zone).fill(.white.opacity(0.001))
                            .contentShape(AnatomyZoneShape(zone: zone))
                    }
                    .buttonStyle(.plain)
                    .frame(width: rect.width, height: rect.height)
                    .position(x: rect.midX, y: rect.midY)
                    .accessibilityLabel(Text(zone.region.title) + Text(" ") + Text(target.laterality == .unspecified ? LocalizedStringResource("") : target.laterality.title))
                    .accessibilityHint("Select this body region")
                    .accessibilityAddTraits(zone.region == selectedRegion && (selectedLaterality == .unspecified || selectedLaterality == target.laterality) ? .isSelected : [])
                }

                if let zone = selectionZone {
                    let point = CGPoint(x: rect.minX+zone.anchor.x*rect.width, y: rect.minY+zone.anchor.y*rect.height)
                    Circle().fill(Theme.green).frame(width: 13, height: 13)
                        .overlay(Circle().stroke(.white, lineWidth: 3))
                        .shadow(color: Theme.green.opacity(0.25), radius: 7)
                        .position(point)
                        .allowsHitTesting(false)
                    VStack(alignment: .leading, spacing: 5) {
                        Text(selectedRegion.title).font(.caption.weight(.semibold)).foregroundStyle(.primary)
                        if selectedLaterality != .unspecified {
                            Text(selectedLaterality.title).font(.caption2).foregroundStyle(.secondary)
                        }
                        Text((assessments.latest(patientID: patient.id, region: selectedRegion,
                            laterality: selectedLaterality == .unspecified ? nil : selectedLaterality)?.status ?? .notAssessed).title)
                            .font(.caption2).foregroundStyle(.secondary)
                    }
                    .padding(12)
                    .frame(width: 140, alignment: .leading)
                    .background(.white.opacity(0.96))
                    .cardStyle(cornerRadius: 16)
                    .position(x: min(max(point.x+83, 78), proxy.size.width-78),
                              y: min(max(point.y+30, 42), proxy.size.height-42))
                    .allowsHitTesting(false)
                }
            }
        }
        .padding(10)
        .accessibilityElement(children: .contain)
    }

    private var selectionZone: AnatomyZone? {
        if selectedLaterality != .unspecified {
            return view.targets.first { $0.zone.region == selectedRegion && $0.laterality == selectedLaterality }?.zone
        }
        return view.zone(for: selectedRegion)
    }
}

struct AnatomyStatusBadge: View {
    let status: AnatomyStatus
    var body: some View {
        Text(status.title).font(.caption.weight(.medium))
            .foregroundStyle(status == .notAssessed ? Color.secondary : status.color)
            .padding(.horizontal, 10).padding(.vertical, 7)
            .background(status.color.opacity(0.1), in: Capsule())
    }
}

#Preview { AnatomyView().environment(PetStore.preview) }
