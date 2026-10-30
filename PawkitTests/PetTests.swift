import Foundation
import Testing
@testable import Pawkit

struct PetTests {
    @Test func ageIsComputedInFullYears() {
        let calendar = Calendar(identifier: .gregorian)
        let birth = calendar.date(from: DateComponents(year: 2020, month: 6, day: 15))!
        let reference = calendar.date(from: DateComponents(year: 2026, month: 6, day: 14))!
        let pet = Pet(name: "Luna", species: .dog, breed: "Labrador", birthDate: birth)

        #expect(pet.age(at: reference, calendar: calendar) == 5)
    }

    @Test func newDetailsAreOptionalAndEncode() throws {
        let pet = Pet(name: "Luna", species: .dog, breed: "", birthDate: .now,
                      sex: .female, weightKg: 12.5, isNeutered: true, microchip: "985 1234")
        let restored = try JSONDecoder().decode(Pet.self, from: JSONEncoder().encode(pet))
        #expect(restored == pet)
        #expect(Pet(name: "Kiwi", species: .bird, breed: "", birthDate: .now).sex == nil)
    }

    @Test func storeAddsAndRemovesPets() {
        let store = PetStore()
        store.add(Pet(name: "Michi", species: .cat, breed: "Siamés", birthDate: .now))
        #expect(store.pets.count == 1)

        store.remove(atOffsets: IndexSet(integer: 0))
        #expect(store.pets.isEmpty)
    }
}

struct UserProfileTests {
    @Test func initialsUseFirstAndLastName() {
        #expect(UserProfile.initials(from: "Juan Pérez") == "JP")
        #expect(UserProfile.initials(from: "  ana maría  gómez ") == "AG")
        #expect(UserProfile.initials(from: "Luna") == "L")
        #expect(UserProfile.initials(from: "   ") == "")
    }

    @Test func fullNameJoinsAndSplits() {
        #expect(UserProfile.fullName(first: " Juan ", last: "Pérez") == "Juan Pérez")
        #expect(UserProfile.fullName(first: "Luna", last: "") == "Luna")
        let parts = UserProfile.splitName("Ana María Gómez")
        #expect(parts.first == "Ana")
        #expect(parts.last == "María Gómez")
    }

    @Test func avatarAlwaysShowsLetters() {
        #expect(UserProfile.avatarInitials(name: "Ana Gómez", email: "x@y.com") == "AG")
        #expect(UserProfile.avatarInitials(name: "", email: "luna@example.com") == "L")
        #expect(UserProfile.avatarInitials(name: " ", email: "") == "JP")
    }
}

struct PetMediaTests {
    @Test func coverIsTheFirstMedia() throws {
        let first = PetMedia.photo(Data([1, 2, 3]))
        let second = PetMedia.photo(Data([4]))
        let pet = Pet(name: "Luna", species: .dog, breed: "", birthDate: .now, media: [first, second])
        #expect(pet.photo == Data([1, 2, 3]))
        #expect(PetMedia.maxCount == 10)
        let restored = try JSONDecoder().decode(Pet.self, from: JSONEncoder().encode(pet))
        #expect(restored.media.map(\.id) == [first.id, second.id])
    }
}

struct PetStoreEditTests {
    @Test func updateReplacesThePetWithTheSameID() {
        let store = PetStore()
        var pet = Pet(name: "Luna", species: .dog, breed: "", birthDate: .now)
        store.add(pet)
        pet.name = "Luna Mía"
        pet.isNeutered = true
        store.update(pet)
        #expect(store.pets.count == 1)
        #expect(store.pets.first?.name == "Luna Mía")
        #expect(store.pets.first?.isNeutered == true)
    }
}
