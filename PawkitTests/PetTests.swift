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
