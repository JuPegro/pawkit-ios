import UIKit
import Testing
@testable import Pawkit

struct HomeCoverTests {
    @Test func generatedDesignsAreBundledWithWideArtwork() throws {
        #expect(HomeCoverOption.designs.count == 4)
        for design in HomeCoverOption.designs {
            let name = try #require(design.assetName)
            let image = try #require(UIImage(named: name)?.cgImage)
            #expect(image.width >= 1600)
            #expect(image.height > 0 && image.width > image.height * 2)
        }
    }

    @Test func existingPhotoIsPreservedUntilAnotherCoverIsChosen() {
        #expect(HomeCoverOption.resolve(savedValue: "", hasPhoto: true) == .photo)
        #expect(HomeCoverOption.resolve(savedValue: "", hasPhoto: false) == .organic)
        #expect(HomeCoverOption.resolve(savedValue: "unknown", hasPhoto: true) == .photo)
        #expect(HomeCoverOption.resolve(savedValue: "photo", hasPhoto: false) == .organic)
        #expect(HomeCoverOption.resolve(savedValue: "original", hasPhoto: true) == .organic)
        #expect(HomeCoverOption.resolve(savedValue: "original", hasPhoto: false) == .organic)
        #expect(HomeCoverOption.resolve(savedValue: "soft", hasPhoto: true) == .soft)
    }
}
