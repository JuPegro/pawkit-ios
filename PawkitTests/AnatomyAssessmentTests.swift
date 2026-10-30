import Foundation
import SwiftUI
import Testing
@testable import Pawkit

struct AnatomyAssessmentTests {
    private func directory() -> URL {
        FileManager.default.temporaryDirectory.appendingPathComponent("anatomy-test-\(UUID().uuidString)")
    }

    @Test func savesRevisionsAndKeepsPatientsAndPracticeSeparate() throws {
        let root = directory()
        defer { try? FileManager.default.removeItem(at: root) }
        let store = AnatomyAssessmentStore(directory: root)
        let luna = AnatomyPatient(id: "luna-test", name: "Luna", isPractice: false)
        let max = AnatomyPatient(id: "max-test", name: "Max", isPractice: false)
        var draft = AnatomyAssessment(patient: luna, region: .frontLegs)
        draft.laterality = .left; draft.status = .finding; draft.finding = "First observation"
        try store.save(draft, at: Date(timeIntervalSince1970: 100))
        draft.finding = "Updated observation"; draft.clinicalImpression = "Manually entered impression"
        try store.save(draft, at: Date(timeIntervalSince1970: 200))
        try store.save(AnatomyAssessment(patient: max, region: .frontLegs))
        try store.save(AnatomyAssessment(patient: .practice, region: .frontLegs))
        let history = store.history(patientID: luna.id, region: .frontLegs)
        #expect(history.count == 2)
        #expect(history[0].finding == "Updated observation")
        #expect(history[1].finding == "First observation")
        #expect(history[0].id != history[1].id)
        #expect(history[0].laterality == .left)
        #expect(store.latest(patientID: luna.id, region: .abdomen) == nil)
        #expect(store.history(patientID: max.id).count == 1)
        #expect(store.history(patientID: AnatomyPatient.practice.id).count == 1)

        let reloaded = AnatomyAssessmentStore(directory: root)
        #expect(!reloaded.hasLoadError)
        #expect(reloaded.records.count == 4)
        #expect(reloaded.latest(patientID: luna.id, region: .frontLegs)?.clinicalImpression == "Manually entered impression")
        #expect(Set(reloaded.savedPatients.map(\.id)) == Set([luna.id, max.id]))
    }

    @Test func leftAndRightNotesRemainDistinctInHistory() throws {
        let root = directory()
        defer { try? FileManager.default.removeItem(at: root) }
        let store = AnatomyAssessmentStore(directory: root)
        var draft = AnatomyAssessment(patient: .practice, region: .hindLegs)
        draft.status = .followUp; draft.finding = "Left limb observation"; draft.laterality = .left
        try store.save(draft)
        draft.finding = "Right limb observation"; draft.laterality = .right
        try store.save(draft)
        let history = store.history(patientID: AnatomyPatient.practice.id, region: .hindLegs)
        #expect(history.count == 2)
        #expect(Set(history.map(\.laterality)) == Set([.left, .right]))
        #expect(store.latest(patientID: AnatomyPatient.practice.id, region: .hindLegs, laterality: .left)?.finding == "Left limb observation")
        #expect(store.latest(patientID: AnatomyPatient.practice.id, region: .hindLegs, laterality: .right)?.finding == "Right limb observation")
    }

    @Test func invalidFindingCannotCreateAnEmptyClinicalRecord() throws {
        let root = directory()
        defer { try? FileManager.default.removeItem(at: root) }
        let store = AnatomyAssessmentStore(directory: root)
        var draft = AnatomyAssessment(patient: .practice, region: .head)
        draft.status = .finding; draft.finding = " \n "
        #expect(!draft.canSave)
        #expect(throws: AnatomyStorageError.self) { try store.save(draft) }
        #expect(store.records.isEmpty)
        draft.status = .noFindings
        #expect(draft.canSave)
        try store.save(draft)
        #expect(store.records.count == 1)
    }

    @Test func corruptArchiveIsNotOverwritten() throws {
        let root = directory()
        defer { try? FileManager.default.removeItem(at: root) }
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        let file = root.appendingPathComponent("assessments-v1.json")
        let existing = Data("unreadable pre-existing data".utf8)
        try existing.write(to: file)
        let store = AnatomyAssessmentStore(directory: root)
        #expect(store.hasLoadError)
        #expect(throws: AnatomyStorageError.self) {
            try store.save(AnatomyAssessment(patient: .practice, region: .neck))
        }
        #expect(try Data(contentsOf: file) == existing)
    }

    @Test func failedWriteDoesNotCommitARecordInMemory() throws {
        let root = directory()
        defer { try? FileManager.default.removeItem(at: root) }
        try Data("not a directory".utf8).write(to: root)
        let store = AnatomyAssessmentStore(directory: root)
        #expect(throws: (any Error).self) { try store.save(AnatomyAssessment(patient: .practice, region: .tail)) }
        #expect(store.records.isEmpty)
    }

    @Test func allVectorRegionsHaveValidCurvesAndSelectableAnchors() throws {
        var covered = Set<AnatomyRegion>()
        for view in DogIllustrationView.allCases {
            #expect(Set(view.zones.map(\.region)).count == view.zones.count)
            #expect(view.zone(for: view.defaultRegion) != nil)
            for zone in view.zones {
                covered.insert(zone.region)
                for curve in zone.contours { #expect(AnatomyZone.parse(curve) != nil) }
                #expect(zone.normalizedPath.contains(zone.anchor))
                #expect(CGRect(x: 0, y: 0, width: 1, height: 1).contains(zone.normalizedPath.boundingRect))
            }
            for target in view.targets { #expect(target.zone.normalizedPath.contains(target.zone.anchor)) }
        }
        #expect(covered == Set(AnatomyRegion.allCases))
        #expect(AnatomyZone.parse("M .2 .2 L 4 .4 Z") == nil)
        #expect(AnatomyZone.parse("M .2 .2 C .4") == nil)
        let fit = DogIllustrationView.fittedRect(in: CGSize(width: 360, height: 420), aspectRatio: 2.0/3.0)
        #expect(fit.width == 280 && fit.height == 420 && fit.minX == 40)
    }

    @Test @MainActor func renderSegmentedViewsForVisualReview() throws {
        let root = directory()
        defer { try? FileManager.default.removeItem(at: root) }
        let store = AnatomyAssessmentStore(directory: root)
        let out = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        for view in DogIllustrationView.allCases {
            let content = AnatomyCanvas(view: view, selectedRegion: view.defaultRegion,
                assessments: store, patient: .practice, onSelect: { _, _ in })
                .frame(width: 360, height: 420).background(.white)
            let renderer = ImageRenderer(content: content)
            renderer.scale = 3
            let image = try #require(renderer.uiImage)
            let data = try #require(image.pngData())
            try data.write(to: out.appendingPathComponent("segmentation-\(view.rawValue)-qa.png"))
        }
    }
}
