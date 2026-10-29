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

    struct CareNeed: Identifiable {
        let id = UUID()
        let icon: Iconly
        let title: LocalizedStringResource
        /// Dato principal, en grande (p. ej. "90 min").
        let value: LocalizedStringResource
        let detail: LocalizedStringResource
    }

    struct MonthlyCost: Identifiable {
        let id = UUID()
        let category: LocalizedStringResource
        let amount: Decimal
        let color: Color
    }

    struct Step: Identifiable {
        let id = UUID()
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

    let care: [CareNeed]
    let monthlyCosts: [MonthlyCost]

    let fee: Decimal
    let feeIncludes: [LocalizedStringResource]
    let steps: [Step]
    let requirements: [LocalizedStringResource]
    let shelter: Shelter

    var monthlyTotal: Decimal { monthlyCosts.reduce(0) { $0 + $1.amount } }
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
        care: [
            CareNeed(icon: .activity, title: "Exercise", value: "90 min", detail: "A day, split in two walks"),
            CareNeed(icon: .bag, title: "Food", value: "2 × 1½ cups", detail: "Large-breed formula"),
            CareNeed(icon: .star, title: "Grooming", value: "3× a week", detail: "Brushing, bath monthly"),
            CareNeed(icon: .calendar, title: "Vet", value: "Every 6 mo", detail: "Routine check-up"),
        ],
        monthlyCosts: [
            MonthlyCost(category: "Food", amount: 3_450, color: Color(red: 0.88, green: 0.64, blue: 0.35)),
            MonthlyCost(category: "Grooming", amount: 1_500, color: Color(red: 0.55, green: 0.70, blue: 0.45)),
            MonthlyCost(category: "Vet & meds", amount: 1_200, color: Color(red: 0.45, green: 0.62, blue: 0.68)),
            MonthlyCost(category: "Toys & treats", amount: 600, color: Color(red: 0.80, green: 0.48, blue: 0.40)),
        ],
        fee: 3_500,
        feeIncludes: ["Vaccines", "Microchip", "Neutering", "First check-up"],
        steps: [
            Step(title: "Apply", detail: "A short form about your home and routine"),
            Step(title: "Interview", detail: "A 20-minute call with the shelter"),
            Step(title: "Meet Max", detail: "Visit him and go for a walk together"),
            Step(title: "Home visit", detail: "We check the space is safe for him"),
            Step(title: "Welcome home", detail: "Sign the agreement and take him home"),
        ],
        requirements: ["Be 21 or older", "ID and proof of address", "A yard or time for daily walks",
                       "Agreement from everyone at home"],
        shelter: Shelter(name: "Hogar Animal RD", address: "Av. Anacaona 27, Santo Domingo",
                         hours: "Mon–Sat · 9:00–17:00", phone: "+1 809 555 0142")
    )
}
