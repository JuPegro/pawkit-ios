import SwiftUI

/// Todo lo que alguien debe saber antes de adoptar una mascota.
struct AdoptionProfile {
    struct Vaccine: Identifiable {
        enum Status { case upToDate, dueSoon, overdue }

        let id = UUID()
        let name: LocalizedStringResource
        let appliedOn: Date
        let nextDue: Date
        let status: Status
    }

    struct LabTest: Identifiable {
        let id = UUID()
        let name: LocalizedStringResource
        let result: LocalizedStringResource
        let isClear: Bool
    }

    struct WeightPoint: Identifiable {
        let id = UUID()
        let date: Date
        let kilograms: Double
    }

    struct Trait: Identifiable {
        let id = UUID()
        let name: LocalizedStringResource
        /// De 1 a 5.
        let level: Int
    }

    struct Compatibility: Identifiable {
        enum Verdict { case yes, caution, no }

        let id = UUID()
        let subject: LocalizedStringResource
        let verdict: Verdict
        let note: LocalizedStringResource
    }

    /// Texto sobre una foto o video de la galería.
    struct MediaCaption {
        let title: LocalizedStringResource
        let detail: LocalizedStringResource
    }

    struct Shelter {
        let name: String
        let address: String
        let hours: LocalizedStringResource
        let phone: String
    }

    let weightKilograms: Double
    let coat: LocalizedStringResource
    let color: LocalizedStringResource
    let birthDate: Date
    let arrivedOn: Date

    let photos: [String]
    let playVideo: String?
    let playCaption: MediaCaption
    let lastPhotoCaption: MediaCaption

    let lastCheckup: Date
    let vet: String
    let clinic: String
    let vaccines: [Vaccine]
    let labTests: [LabTest]
    let isNeutered: Bool
    let microchip: String?
    let dewormedOn: Date

    let weightHistory: [WeightPoint]
    let healthyWeight: ClosedRange<Double>

    let traits: [Trait]
    let skills: [LocalizedStringResource]
    let compatibility: [Compatibility]


    let fee: Decimal
    let feeIncludes: [LocalizedStringResource]
    let requirements: [LocalizedStringResource]
    let shelter: Shelter

}

extension AdoptionProfile {
    private static func date(_ year: Int, _ month: Int, _ day: Int = 1) -> Date {
        Calendar(identifier: .gregorian).date(from: DateComponents(year: year, month: month, day: day))!
    }

    static let max = AdoptionProfile(
        weightKilograms: 32,
        coat: "Long, double coat",
        color: "Red gold",
        birthDate: date(2024, 3, 14),
        arrivedOn: date(2026, 9, 14),
        photos: ["max-sitting", "max-portrait", "max-smile", "max-kid"],
        playVideo: "max-play",
        playCaption: MediaCaption(title: "Playtime", detail: "Fetch, jumps and zero chill"),
        lastPhotoCaption: MediaCaption(title: "Gentle with kids", detail: "Here with Sofía, a shelter volunteer"),
        lastCheckup: date(2026, 10, 12),
        vet: "Dr. Ana Reyes",
        clinic: "VetPlus Piantini",
        vaccines: [
            Vaccine(name: "Rabies", appliedOn: date(2026, 9, 20), nextDue: date(2027, 9, 20), status: .upToDate),
            Vaccine(name: "DHPP (distemper, parvo)", appliedOn: date(2026, 9, 20), nextDue: date(2027, 9, 20),
                    status: .upToDate),
            Vaccine(name: "Leptospirosis", appliedOn: date(2026, 9, 27), nextDue: date(2027, 9, 27), status: .upToDate),
            Vaccine(name: "Bordetella (kennel cough)", appliedOn: date(2025, 11, 10), nextDue: date(2026, 11, 10),
                    status: .dueSoon),
        ],
        labTests: [
            LabTest(name: "Heartworm", result: "Negative", isClear: true),
            LabTest(name: "Ehrlichia (tick fever)", result: "Negative", isClear: true),
            LabTest(name: "Parvovirus", result: "Negative", isClear: true),
            LabTest(name: "Hip screening", result: "Good", isClear: true),
            LabTest(name: "Blood panel", result: "Normal", isClear: true),
            LabTest(name: "Skin", result: "Mild allergy", isClear: false),
        ],
        isNeutered: true,
        microchip: "985 112 004 736 201",
        dewormedOn: date(2026, 10, 1),
        weightHistory: [
            WeightPoint(date: date(2025, 11), kilograms: 27.4),
            WeightPoint(date: date(2026, 1), kilograms: 28.6),
            WeightPoint(date: date(2026, 3), kilograms: 29.9),
            WeightPoint(date: date(2026, 5), kilograms: 30.8),
            WeightPoint(date: date(2026, 7), kilograms: 31.1),
            WeightPoint(date: date(2026, 9), kilograms: 31.6),
            WeightPoint(date: date(2026, 10), kilograms: 32.0),
        ],
        healthyWeight: 29...34,
        traits: [
            Trait(name: "Energy", level: 4),
            Trait(name: "Affection", level: 5),
            Trait(name: "Trainability", level: 4),
            Trait(name: "Playfulness", level: 5),
            Trait(name: "Barking", level: 2),
        ],
        skills: ["House-trained", "Walks on leash", "Sit · stay · paw", "Crate-trained", "Loves fetch"],
        compatibility: [
            Compatibility(subject: "Kids", verdict: .yes, note: "Gentle and patient"),
            Compatibility(subject: "Dogs", verdict: .yes, note: "Plays well with calm dogs"),
            Compatibility(subject: "Cats", verdict: .caution, note: "Needs a slow introduction"),
            Compatibility(subject: "Apartment", verdict: .no, note: "Needs a yard or long walks"),
        ],
        fee: 3_500,
        feeIncludes: ["Vaccines", "Microchip", "Neutering", "First check-up"],
        requirements: ["Be 21 or older", "ID and proof of address", "A yard or time for daily walks",
                       "Agreement from everyone at home"],
        shelter: Shelter(name: "Hogar Animal RD", address: "Av. Anacaona 27, Santo Domingo",
                         hours: "Mon–Sat · 9:00–17:00", phone: "+1 809 555 0142")
    )

    static let milo = AdoptionProfile(
        weightKilograms: 5.4,
        coat: "Long, silky coat",
        color: "Brown tabby",
        birthDate: date(2023, 6, 2),
        arrivedOn: date(2026, 8, 20),
        photos: ["milo-sitting", "milo-portrait", "milo-brush", "milo-treat"],
        playVideo: "milo-play",
        playCaption: MediaCaption(title: "Couch time", detail: "Head scratches are his love language"),
        lastPhotoCaption: MediaCaption(title: "Treat o'clock", detail: "Gently takes snacks from your hand"),
        lastCheckup: date(2026, 10, 5),
        vet: "Dr. Ana Reyes",
        clinic: "VetPlus Piantini",
        vaccines: [
            Vaccine(name: "Rabies", appliedOn: date(2026, 8, 25), nextDue: date(2027, 8, 25), status: .upToDate),
            Vaccine(name: "FVRCP (feline distemper)", appliedOn: date(2026, 8, 25), nextDue: date(2027, 8, 25),
                    status: .upToDate),
            Vaccine(name: "FeLV (feline leukemia)", appliedOn: date(2025, 11, 18), nextDue: date(2026, 11, 18),
                    status: .dueSoon),
        ],
        labTests: [
            LabTest(name: "FIV / FeLV", result: "Negative", isClear: true),
            LabTest(name: "Blood panel", result: "Normal", isClear: true),
            LabTest(name: "Kidney values", result: "Normal", isClear: true),
            LabTest(name: "Dental", result: "Mild tartar", isClear: false),
        ],
        isNeutered: true,
        microchip: "985 112 004 819 377",
        dewormedOn: date(2026, 9, 28),
        weightHistory: [
            WeightPoint(date: date(2025, 11), kilograms: 4.6),
            WeightPoint(date: date(2026, 1), kilograms: 4.8),
            WeightPoint(date: date(2026, 3), kilograms: 5.0),
            WeightPoint(date: date(2026, 5), kilograms: 5.1),
            WeightPoint(date: date(2026, 7), kilograms: 5.2),
            WeightPoint(date: date(2026, 9), kilograms: 5.3),
            WeightPoint(date: date(2026, 10), kilograms: 5.4),
        ],
        healthyWeight: 4.5...6.5,
        traits: [
            Trait(name: "Energy", level: 2),
            Trait(name: "Affection", level: 5),
            Trait(name: "Independence", level: 3),
            Trait(name: "Playfulness", level: 3),
            Trait(name: "Vocal", level: 2),
        ],
        skills: ["Litter-trained", "Uses a scratching post", "Comes when called", "Carrier-trained"],
        compatibility: [
            Compatibility(subject: "Kids", verdict: .yes, note: "Calm with gentle kids"),
            Compatibility(subject: "Cats", verdict: .yes, note: "Lived with two other cats"),
            Compatibility(subject: "Dogs", verdict: .caution, note: "Only with calm dogs"),
            Compatibility(subject: "Apartment", verdict: .yes, note: "Perfect for indoor life"),
        ],
        fee: 2_000,
        feeIncludes: ["Vaccines", "Microchip", "Neutering", "First check-up"],
        requirements: ["Be 21 or older", "ID and proof of address", "Screens on windows and balconies",
                       "Agreement from everyone at home"],
        shelter: Shelter(name: "Hogar Animal RD", address: "Av. Anacaona 27, Santo Domingo",
                         hours: "Mon–Sat · 9:00–17:00", phone: "+1 809 555 0142")
    )
}
