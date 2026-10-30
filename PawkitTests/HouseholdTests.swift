import Foundation
import Testing
@testable import Pawkit

struct HouseholdTests {
    @Test func adoptionInterestsSurviveStorage() throws {
        var interests = AdoptionInterests()
        #expect(interests.isEmpty)
        interests.animals = [.dog, .rabbit]
        interests.sizes = [.small]
        let restored = try #require(AdoptionInterests(rawValue: interests.rawValue))
        #expect(restored == interests)
        #expect(restored.titles.count == 3)
        // Lo guardado antes con edades se sigue leyendo.
        let legacy = try #require(AdoptionInterests(rawValue: #"{"animals":["cat"],"sizes":[],"ages":["young"]}"#))
        #expect(legacy.animals == [.cat])
    }

    @Test func coOwnersSaveUpdateAndRemove() throws {
        var list = CoOwnerList()
        var ana = CoOwner(name: "Ana Gómez", relation: .partner, email: "ana@example.com")
        list.save(ana)
        list.save(CoOwner(name: "Leo", relation: .child))
        ana.relation = .friend
        list.save(ana)
        #expect(list.items.count == 2)
        #expect(list.items.first?.relation == .friend)
        #expect(ana.initials == "AG")

        let restored = try #require(CoOwnerList(rawValue: list.rawValue))
        #expect(restored == list)
        #expect(restored.items.first?.color == ana.color)

        list.remove(ana)
        #expect(list.items.map(\.name) == ["Leo"])
    }

    @Test func invalidStorageFallsBack() {
        #expect(AdoptionInterests(rawValue: "nope") == nil)
        #expect(CoOwnerList(rawValue: "{") == nil)
    }
}
