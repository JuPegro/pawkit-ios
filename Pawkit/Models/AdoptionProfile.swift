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

    static let lola = AdoptionProfile(
        weightKilograms: 6.2,
        coat: "Short, smooth coat",
        color: "Tricolor",
        birthDate: date(2026, 5, 22),
        arrivedOn: date(2026, 9, 30),
        photos: ["lola-sitting", "lola-portrait", "lola-resting", "lola-harness"],
        playVideo: nil,
        playCaption: MediaCaption(title: "Nose on duty", detail: "Every walk is a new adventure"),
        lastPhotoCaption: MediaCaption(title: "Sunny breaks", detail: "Loves a nap in the grass"),
        lastCheckup: date(2026, 10, 14),
        vet: "Dr. Luis Peña",
        clinic: "VetPlus Santiago",
        vaccines: [
            Vaccine(name: "DHPP (distemper, parvo)", appliedOn: date(2026, 10, 1), nextDue: date(2026, 11, 1),
                    status: .dueSoon),
            Vaccine(name: "Rabies", appliedOn: date(2026, 10, 1), nextDue: date(2027, 10, 1), status: .upToDate),
            Vaccine(name: "Leptospirosis", appliedOn: date(2026, 10, 15), nextDue: date(2027, 10, 15),
                    status: .upToDate),
        ],
        labTests: [
            LabTest(name: "Parvovirus", result: "Negative", isClear: true),
            LabTest(name: "Intestinal parasites", result: "Negative", isClear: true),
            LabTest(name: "Blood panel", result: "Normal", isClear: true),
            LabTest(name: "Ears", result: "Clean", isClear: true),
        ],
        isNeutered: false,
        microchip: "985 112 004 902 158",
        dewormedOn: date(2026, 10, 10),
        weightHistory: [
            WeightPoint(date: date(2026, 7), kilograms: 3.1),
            WeightPoint(date: date(2026, 8), kilograms: 4.0),
            WeightPoint(date: date(2026, 9), kilograms: 5.1),
            WeightPoint(date: date(2026, 10), kilograms: 6.2),
        ],
        healthyWeight: 5...7.5,
        traits: [
            Trait(name: "Energy", level: 5),
            Trait(name: "Affection", level: 4),
            Trait(name: "Curiosity", level: 5),
            Trait(name: "Playfulness", level: 5),
            Trait(name: "Barking", level: 3),
        ],
        skills: ["Learning to walk on leash", "Knows her name", "Sit"],
        compatibility: [
            Compatibility(subject: "Kids", verdict: .yes, note: "Playful and gentle"),
            Compatibility(subject: "Dogs", verdict: .yes, note: "Loves other puppies"),
            Compatibility(subject: "Cats", verdict: .caution, note: "Chases when excited"),
            Compatibility(subject: "Apartment", verdict: .caution, note: "Needs daily walks and play"),
        ],
        fee: 3_000,
        feeIncludes: ["Vaccines", "Microchip", "Neutering voucher", "First check-up"],
        requirements: ["Be 21 or older", "ID and proof of address", "Time for training and walks",
                       "Agreement from everyone at home"],
        shelter: Shelter(name: "Hogar Animal RD", address: "Calle del Sol 112, Santiago",
                         hours: "Mon–Sat · 9:00–17:00", phone: "+1 809 555 0176")
    )

    static let bunnies = AdoptionProfile(
        weightKilograms: 1.9,
        coat: "Soft, short coat",
        color: "Cinnamon and white",
        birthDate: date(2025, 9, 10),
        arrivedOn: date(2026, 9, 2),
        photos: ["bunnies-bed", "bunnies-canela", "bunnies-nube", "bunnies-kid", "bunnies-family"],
        playVideo: "bunnies-cuddle",
        playCaption: MediaCaption(title: "Always together", detail: "Canela leads, Nube follows"),
        lastPhotoCaption: MediaCaption(title: "Family time", detail: "Calm and curious around kids"),
        lastCheckup: date(2026, 10, 8),
        vet: "Dra. Carmen Ruiz",
        clinic: "Exotic Vet Naco",
        vaccines: [
            Vaccine(name: "RHDV2 (hemorrhagic disease)", appliedOn: date(2026, 9, 5), nextDue: date(2027, 9, 5),
                    status: .upToDate),
            Vaccine(name: "Myxomatosis", appliedOn: date(2026, 9, 5), nextDue: date(2027, 3, 5), status: .upToDate),
        ],
        labTests: [
            LabTest(name: "Teeth", result: "Healthy", isClear: true),
            LabTest(name: "Intestinal parasites", result: "Negative", isClear: true),
            LabTest(name: "Ear mites", result: "Negative", isClear: true),
            LabTest(name: "Skin", result: "Healthy", isClear: true),
        ],
        isNeutered: true,
        microchip: nil,
        dewormedOn: date(2026, 9, 20),
        weightHistory: [
            WeightPoint(date: date(2026, 5), kilograms: 1.6),
            WeightPoint(date: date(2026, 7), kilograms: 1.75),
            WeightPoint(date: date(2026, 9), kilograms: 1.85),
            WeightPoint(date: date(2026, 10), kilograms: 1.9),
        ],
        healthyWeight: 1.5...2.5,
        traits: [
            Trait(name: "Energy", level: 3),
            Trait(name: "Affection", level: 4),
            Trait(name: "Curiosity", level: 4),
            Trait(name: "Independence", level: 3),
            Trait(name: "Playfulness", level: 3),
        ],
        skills: ["Litter-trained", "Comes for treats", "Used to being held"],
        compatibility: [
            Compatibility(subject: "Kids", verdict: .caution, note: "Best with calm, older kids"),
            Compatibility(subject: "Cats", verdict: .caution, note: "Only very calm cats"),
            Compatibility(subject: "Dogs", verdict: .no, note: "Dogs stress them out"),
            Compatibility(subject: "Apartment", verdict: .yes, note: "Ideal with a safe play area"),
        ],
        fee: 1_500,
        feeIncludes: ["Vaccines", "Neutering", "First check-up", "Starter hay kit"],
        requirements: ["Adopt both together", "Be 21 or older", "Indoor space safe from cables",
                       "Agreement from everyone at home"],
        shelter: Shelter(name: "Hogar Animal RD", address: "Av. Anacaona 27, Santo Domingo",
                         hours: "Mon–Sat · 9:00–17:00", phone: "+1 809 555 0142")
    )

    static let kiwi = AdoptionProfile(
        weightKilograms: 0.42,
        coat: "Green feathers, blue forehead",
        color: "Green and yellow",
        birthDate: date(2020, 4, 12),
        arrivedOn: date(2026, 7, 28),
        photos: ["kiwi-02", "kiwi-04", "kiwi-03", "kiwi-01", "kiwi-05", "kiwi-06", "kiwi-07", "kiwi-08",
                 "kiwi-09", "kiwi-10", "kiwi-11", "kiwi-12"],
        playVideo: nil,
        playCaption: MediaCaption(title: "Hand-friendly", detail: "Steps up and enjoys gentle scratches"),
        lastPhotoCaption: MediaCaption(title: "Upside down", detail: "His favorite way to say hello"),
        lastCheckup: date(2026, 10, 2),
        vet: "Dra. Carmen Ruiz",
        clinic: "Exotic Vet Naco",
        vaccines: [
            Vaccine(name: "Polyomavirus (avian)", appliedOn: date(2026, 8, 4), nextDue: date(2027, 8, 4),
                    status: .upToDate),
        ],
        labTests: [
            LabTest(name: "Psittacosis", result: "Negative", isClear: true),
            LabTest(name: "Fecal exam", result: "Negative", isClear: true),
            LabTest(name: "Beak and nails", result: "Trimmed", isClear: true),
            LabTest(name: "Feathers", result: "Minor wear", isClear: false),
        ],
        isNeutered: false,
        microchip: "985 112 004 677 042",
        dewormedOn: date(2026, 8, 4),
        weightHistory: [
            WeightPoint(date: date(2026, 8), kilograms: 0.39),
            WeightPoint(date: date(2026, 9), kilograms: 0.41),
            WeightPoint(date: date(2026, 10), kilograms: 0.42),
        ],
        healthyWeight: 0.35...0.5,
        traits: [
            Trait(name: "Energy", level: 4),
            Trait(name: "Affection", level: 4),
            Trait(name: "Talking", level: 4),
            Trait(name: "Playfulness", level: 4),
            Trait(name: "Noise", level: 4),
        ],
        skills: ["Steps up on your hand", "Says \u{201C}hola\u{201D}", "Whistles songs", "Takes treats gently"],
        compatibility: [
            Compatibility(subject: "Kids", verdict: .caution, note: "Only with older, calm kids"),
            Compatibility(subject: "Cats", verdict: .no, note: "Cats see him as prey"),
            Compatibility(subject: "Dogs", verdict: .caution, note: "Only very calm dogs, supervised"),
            Compatibility(subject: "Apartment", verdict: .caution, note: "He is loud at sunrise"),
        ],
        fee: 2_500,
        feeIncludes: ["Vet check-up", "Microchip", "Starter seed mix", "Care guide"],
        requirements: ["Be 21 or older", "A large cage and daily time out of it",
                       "Access to an avian vet", "Agreement from everyone at home"],
        shelter: Shelter(name: "Hogar Animal RD", address: "Calle Duarte 45, La Romana",
                         hours: "Mon–Sat · 9:00–17:00", phone: "+1 809 555 0193")
    )
}
