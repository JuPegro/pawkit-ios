import SwiftUI

struct FeedAuthor {
    let name: String
    let initials: String
    let color: Color
    var isFollowed = false
}

/// Imagen de una publicación. Por ahora es un fondo con ilustración; luego vendrá una foto.
struct FeedSlide: Identifiable {
    let id = UUID()
    let symbol: String
    let colors: [Color]
    var headline: LocalizedStringResource?
    var subheadline: LocalizedStringResource?
    /// Video del bundle (sin extensión, .mp4) que reemplaza la ilustración.
    var video: String?
    /// Foto del catálogo de assets que reemplaza la ilustración.
    var photo: String?
}

/// La mascota en adopción de una publicación.
struct FeedPet {
    enum Sex {
        case male, female

        var title: LocalizedStringResource {
            switch self {
            case .male: "Male"
            case .female: "Female"
            }
        }
    }

    enum Size {
        case small, medium, large

        var title: LocalizedStringResource {
            switch self {
            case .small: "Small"
            case .medium: "Medium"
            case .large: "Large"
            }
        }
    }

    let name: String
    let breed: LocalizedStringResource
    let ageInYears: Int
    /// Para mascotas de menos de un año: la edad se muestra en meses.
    var ageInMonths: Int?
    let sex: Sex
    let size: Size
    let location: String
    var profile: AdoptionProfile?

    var age: Text {
        if let ageInMonths, ageInYears == 0 {
            Text("\(ageInMonths) months")
        } else {
            Text("\(ageInYears) years")
        }
    }
}

struct FeedPost: Identifiable {
    enum Layout { case full, medium }

    let id = UUID()
    /// `medium`: tarjeta de media altura que va en pareja con otra mediana.
    var layout: Layout = .full
    let author: FeedAuthor
    var pet: FeedPet?
    let date: Date
    let slides: [FeedSlide]
    let caption: LocalizedStringResource
    /// Variante de la tarjeta grande: tira con las fotos y videos de la mascota en lugar del texto.
    var showsMediaStrip = false
}

struct FeedShop: Identifiable {
    let id = UUID()
    let name: String
    let rating: Double
    let reviews: Int
    let products: [Product]
    var isFollowed = false
}

enum FeedItem: Identifiable {
    case post(FeedPost)
    case shop(FeedShop)

    var slides: [FeedSlide] {
        if case .post(let post) = self { post.slides } else { [] }
    }

    var id: UUID {
        switch self {
        case .post(let post): post.id
        case .shop(let shop): shop.id
        }
    }

    var isFollowed: Bool {
        switch self {
        case .post(let post): post.author.isFollowed
        case .shop(let shop): shop.isFollowed
        }
    }

    /// Tarjetas que ocupan media pantalla y van de dos en dos.
    var isMedium: Bool {
        switch self {
        case .post(let post): post.layout == .medium
        case .shop: true
        }
    }
}

/// Lo que ocupa una pantalla del feed: una tarjeta grande o dos medianas.
enum FeedPage: Identifiable {
    case single(FeedItem)
    case pair(FeedItem, FeedItem)

    var id: UUID {
        switch self {
        case .single(let item): item.id
        case .pair(let first, _): first.id
        }
    }

    /// Agrupa tarjetas medianas consecutivas de dos en dos; el resto va de a una por página.
    static func paginate(_ items: [FeedItem]) -> [FeedPage] {
        var pages: [FeedPage] = []
        var index = items.startIndex
        while index < items.endIndex {
            if items[index].isMedium, index + 1 < items.endIndex, items[index + 1].isMedium {
                pages.append(.pair(items[index], items[index + 1]))
                index += 2
            } else {
                pages.append(.single(items[index]))
                index += 1
            }
        }
        return pages
    }
}

enum FeedCatalog {
    private static func ago(hours: Double) -> Date {
        .now.addingTimeInterval(-hours * 3_600)
    }

    private static let deals = ShopCatalog.deals
    private static let recommended = ShopCatalog.recommended

    static let items: [FeedItem] = [
        .post(FeedPost(
            author: FeedAuthor(name: "Hogar Animal RD", initials: "HA", color: .orange, isFollowed: true),
            pet: FeedPet(name: "Max", breed: "Golden Retriever", ageInYears: 2, sex: .male, size: .large,
                         location: "Santo Domingo", profile: .max),
            date: ago(hours: 3),
            slides: [
                FeedSlide(symbol: "dog.fill", colors: [.orange, .pink], video: "golden-spa"),
                FeedSlide(symbol: "bubbles.and.sparkles.fill", colors: [.teal, .blue]),
                FeedSlide(symbol: "scissors", colors: [.purple, .pink]),
            ],
            caption: "Max is looking for a forever home 🏡 Friendly, vaccinated and great with kids."
        )),
        .post(FeedPost(
            author: FeedAuthor(name: "Hogar Animal RD", initials: "HA", color: .orange, isFollowed: true),
            pet: FeedPet(name: "Milo", breed: "Maine Coon mix", ageInYears: 3, sex: .male, size: .medium,
                         location: "Santo Domingo", profile: .milo),
            date: ago(hours: 20),
            slides: [
                FeedSlide(symbol: "cat.fill", colors: [.gray, .brown], video: "milo-cuddle"),
                FeedSlide(symbol: "cat.fill", colors: [.gray, .brown], video: "milo-closeup"),
                FeedSlide(symbol: "cat.fill", colors: [.gray, .brown], video: "milo-couch"),
                FeedSlide(symbol: "cat.fill", colors: [.gray, .brown], video: "milo-lap"),
            ],
            caption: "Milo is a gentle giant who melts with every head scratch 🐾 Calm, vaccinated and ready for a cozy home."
        )),
        .post(FeedPost(
            layout: .medium,
            author: FeedAuthor(name: "Hogar Animal RD", initials: "HA", color: .orange, isFollowed: true),
            pet: FeedPet(name: "Lola", breed: "Beagle", ageInYears: 0, ageInMonths: 5, sex: .female, size: .small,
                         location: "Santiago", profile: .lola),
            date: ago(hours: 30),
            slides: [FeedSlide(symbol: "dog.fill", colors: [.orange, .brown])],
            caption: "Lola is a curious little beagle who loves sunny walks 🌿 Vaccinated and ready for her first home."
        )),
        .post(FeedPost(
            layout: .medium,
            author: FeedAuthor(name: "Hogar Animal RD", initials: "HA", color: .orange),
            pet: FeedPet(name: "Canela & Nube", breed: "Bonded rabbit pair", ageInYears: 1, sex: .female, size: .small,
                         location: "Santo Domingo", profile: .bunnies),
            date: ago(hours: 48),
            slides: [FeedSlide(symbol: "hare.fill", colors: [.brown, .gray], video: "bunnies-bed-play")],
            caption: "Canela and Nube are inseparable 🐰 They're adopted together and love quiet, cozy homes."
        )),
        .post(FeedPost(
            author: FeedAuthor(name: "Hogar Animal RD", initials: "HA", color: .orange),
            pet: FeedPet(name: "Kiwi", breed: "Blue-fronted Amazon", ageInYears: 6, sex: .male, size: .medium,
                         location: "La Romana", profile: .kiwi),
            date: ago(hours: 40),
            slides: ["kiwi-02", "kiwi-04", "kiwi-08", "kiwi-05", "kiwi-01"].map {
                FeedSlide(symbol: "bird.fill", colors: [.green, .yellow], photo: $0)
            },
            caption: "Kiwi is a chatty Amazon parrot who whistles every morning 🦜 He knows a few words and loves company.",
            showsMediaStrip: true
        )),
    ]
}
