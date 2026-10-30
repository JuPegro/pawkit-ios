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
    let sex: Sex
    let size: Size
    let location: String
    var profile: AdoptionProfile?
}

struct FeedPost: Identifiable {
    let id = UUID()
    let author: FeedAuthor
    var pet: FeedPet?
    let date: Date
    let slides: [FeedSlide]
    let caption: LocalizedStringResource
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
}

/// Lo que ocupa una pantalla del feed: una tarjeta grande o dos medianas.
enum FeedPage: Identifiable {
    case single(FeedItem)
    case pair(FeedShop, FeedShop)

    var id: UUID {
        switch self {
        case .single(let item): item.id
        case .pair(let first, _): first.id
        }
    }

    /// Agrupa tiendas consecutivas de dos en dos; el resto va de a una por página.
    static func paginate(_ items: [FeedItem]) -> [FeedPage] {
        var pages: [FeedPage] = []
        var index = items.startIndex
        while index < items.endIndex {
            if case .shop(let first) = items[index],
               index + 1 < items.endIndex,
               case .shop(let second) = items[index + 1] {
                pages.append(.pair(first, second))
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
    ]
}
