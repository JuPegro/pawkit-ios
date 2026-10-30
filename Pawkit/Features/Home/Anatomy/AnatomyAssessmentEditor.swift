import SwiftUI

struct AnatomyAssessmentEditor: View {
    @Environment(\.dismiss) private var dismiss
    @State private var draft: AnatomyAssessment
    @State private var errorMessage: String?
    let onSave: (AnatomyAssessment) throws -> Void

    init(draft: AnatomyAssessment, onSave: @escaping (AnatomyAssessment) throws -> Void) {
        _draft = State(initialValue: draft)
        self.onSave = onSave
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    LabeledContent("Patient", value: draft.patient.isPractice ? String(localized: "Practice record") : draft.patient.name)
                    LabeledContent("Selected region") { Text(draft.region.title) }
                    Picker("Laterality", selection: $draft.laterality) {
                        ForEach(AnatomyLaterality.allCases) { Text($0.title).tag($0) }
                    }
                    Picker("Assessment status", selection: $draft.status) {
                        ForEach(AnatomyStatus.allCases) { Text($0.title).tag($0) }
                    }
                } footer: {
                    if draft.patient.isPractice { Text("Practice record · not linked to a pet.") }
                }

                Section {
                    TextField("Describe the observed finding", text: $draft.finding, axis: .vertical)
                        .lineLimit(3...8)
                        .accessibilityLabel("Observed finding")
                } header: { Text("Observed finding") }
                footer: {
                    if !draft.canSave { Text("A finding description is required for follow-up or finding status.") }
                }

                Section("Clinical impression / diagnosis") {
                    TextField("Enter a clinical impression manually", text: $draft.clinicalImpression, axis: .vertical)
                        .lineLimit(3...6)
                        .accessibilityLabel("Clinical impression / diagnosis")
                }
                Section("Plan / follow-up") {
                    TextField("Add a plan or next review", text: $draft.plan, axis: .vertical)
                        .lineLimit(3...6)
                        .accessibilityLabel("Plan / follow-up")
                }
                Section {
                    TextField("Professional / author (optional)", text: $draft.recordedBy)
                        .textContentType(.name)
                } footer: {
                    Text("This record is entered manually. The illustration does not generate diagnoses. Each save preserves a new revision on this device.")
                }
            }
            .navigationTitle(Text(draft.region.title))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        do { try onSave(draft); dismiss() }
                        catch { errorMessage = error.localizedDescription }
                    }
                    .disabled(!draft.canSave)
                }
            }
            .alert("Could not save assessment", isPresented: Binding(get: { errorMessage != nil }, set: { if !$0 { errorMessage = nil } })) {
                Button("OK") { errorMessage = nil }
            } message: { Text(errorMessage ?? "") }
        }
    }
}

struct AnatomyHistoryView: View {
    @Environment(\.dismiss) private var dismiss
    let patient: AnatomyPatient
    let region: AnatomyRegion
    let records: [AnatomyAssessment]

    var body: some View {
        NavigationStack {
            List {
                Section {
                    LabeledContent("Patient", value: patient.isPractice ? String(localized: "Practice record") : patient.name)
                    LabeledContent("Selected region") { Text(region.title) }
                }
                ForEach(records) { record in
                    Section {
                        HStack {
                            Text(record.updatedAt, format: .dateTime.day().month(.abbreviated).year().hour().minute())
                                .font(.subheadline.weight(.medium))
                            Spacer()
                            AnatomyStatusBadge(status: record.status)
                        }
                        Text(record.laterality.title).font(.caption).foregroundStyle(.secondary)
                        if !record.finding.isEmpty { LabeledContent("Observed finding", value: record.finding) }
                        if !record.clinicalImpression.isEmpty { LabeledContent("Clinical impression / diagnosis", value: record.clinicalImpression) }
                        if !record.plan.isEmpty { LabeledContent("Plan / follow-up", value: record.plan) }
                        if !record.recordedBy.isEmpty { LabeledContent("Recorded by", value: record.recordedBy) }
                    }
                }
            }
            .textSelection(.enabled)
            .navigationTitle("Assessment history")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
        }
    }
}
