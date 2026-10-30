import Foundation
import Observation

enum AnatomyRegion: String, CaseIterable, Codable, Identifiable {
    case head, neck, thorax, abdomen, back, frontLegs, hindLegs, tail
    var id: String { rawValue }
    var title: LocalizedStringResource {
        switch self {
        case .head: "Head"
        case .neck: "Neck"
        case .thorax: "Thorax"
        case .abdomen: "Abdomen"
        case .back: "Back region"
        case .frontLegs: "Forelimbs"
        case .hindLegs: "Hindlimbs"
        case .tail: "Tail"
        }
    }
}

enum AnatomyStatus: String, CaseIterable, Codable, Identifiable {
    case notAssessed, noFindings, followUp, finding
    var id: String { rawValue }
    var title: LocalizedStringResource {
        switch self {
        case .notAssessed: "Not assessed"
        case .noFindings: "No findings"
        case .followUp: "Follow-up"
        case .finding: "Finding recorded"
        }
    }
}

enum AnatomyLaterality: String, CaseIterable, Codable, Identifiable {
    case unspecified, left, right, bilateral, midline
    var id: String { rawValue }
    var title: LocalizedStringResource {
        switch self {
        case .unspecified: "Unspecified side"
        case .left: "Patient's left"
        case .right: "Patient's right"
        case .bilateral: "Bilateral"
        case .midline: "Midline"
        }
    }
}

struct AnatomyPatient: Codable, Hashable, Identifiable {
    let id: String
    var name: String
    let isPractice: Bool

    static let practice = AnatomyPatient(id: "practice", name: "", isPractice: true)
    init(pet: Pet) { id = pet.id.uuidString; name = pet.name; isPractice = false }
    init(id: String, name: String, isPractice: Bool) {
        self.id = id; self.name = name; self.isPractice = isPractice
    }
}

/// Each save is a revision. No diagnosis or status is derived from the artwork.
struct AnatomyAssessment: Codable, Identifiable, Equatable {
    var id = UUID()
    var patient: AnatomyPatient
    var region: AnatomyRegion
    var laterality: AnatomyLaterality = .unspecified
    var status: AnatomyStatus = .notAssessed
    var finding = ""
    var clinicalImpression = ""
    var plan = ""
    var recordedBy = ""
    var updatedAt: Date = .now

    var canSave: Bool {
        // A follow-up or a finding needs an actual observation; empty/no-findings is deliberate.
        switch status {
        case .finding, .followUp:
            !finding.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        case .notAssessed, .noFindings: true
        }
    }
}

enum AnatomyStorageError: LocalizedError {
    case unreadableArchive, invalidAssessment
    var errorDescription: String? {
        switch self {
        case .unreadableArchive: String(localized: "The saved assessments could not be read. Existing data has not been replaced.")
        case .invalidAssessment: String(localized: "Describe the finding before saving this status.")
        }
    }
}

@Observable
final class AnatomyAssessmentStore {
    private(set) var records: [AnatomyAssessment] = []
    private(set) var hasLoadError = false
    private let fileURL: URL

    init(directory: URL? = nil) {
        let root = directory ?? FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("Anatomy", isDirectory: true)
        fileURL = root.appendingPathComponent("assessments-v1.json")
        guard FileManager.default.fileExists(atPath: fileURL.path) else { return }
        do { records = try JSONDecoder().decode([AnatomyAssessment].self, from: Data(contentsOf: fileURL)) }
        catch { hasLoadError = true }
    }

    var savedPatients: [AnatomyPatient] {
        // Preserve a snapshot even if PetStore's in-memory collection is later cleared.
        var patients: [String: AnatomyPatient] = [:]
        for record in records.sorted(by: { $0.updatedAt < $1.updatedAt }) where !record.patient.isPractice {
            patients[record.patient.id] = record.patient
        }
        return patients.values.sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
    }

    func history(patientID: String, region: AnatomyRegion? = nil) -> [AnatomyAssessment] {
        records.filter { $0.patient.id == patientID && (region == nil || $0.region == region) }
            .sorted { $0.updatedAt > $1.updatedAt }
    }

    func latest(patientID: String, region: AnatomyRegion, laterality: AnatomyLaterality? = nil) -> AnatomyAssessment? {
        history(patientID: patientID, region: region).first { record in
            guard let laterality else { return true }
            return record.laterality == laterality || record.laterality == .bilateral
        }
    }

    func save(_ draft: AnatomyAssessment, at date: Date = .now) throws {
        guard !hasLoadError else { throw AnatomyStorageError.unreadableArchive }
        guard draft.canSave else { throw AnatomyStorageError.invalidAssessment }
        var revision = draft
        revision.id = UUID()
        revision.updatedAt = date
        revision.finding = draft.finding.trimmingCharacters(in: .whitespacesAndNewlines)
        revision.clinicalImpression = draft.clinicalImpression.trimmingCharacters(in: .whitespacesAndNewlines)
        revision.plan = draft.plan.trimmingCharacters(in: .whitespacesAndNewlines)
        revision.recordedBy = draft.recordedBy.trimmingCharacters(in: .whitespacesAndNewlines)
        let candidate = records + [revision]
        let data = try JSONEncoder().encode(candidate)
        try FileManager.default.createDirectory(at: fileURL.deletingLastPathComponent(), withIntermediateDirectories: true)
        try data.write(to: fileURL, options: [.atomic, .completeFileProtection])
        records = candidate
    }
}
