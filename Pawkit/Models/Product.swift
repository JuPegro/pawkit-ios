import SwiftUI

/// Para quién es un producto.
enum PetKind: CaseIterable, Identifiable, Hashable {
    case dog, cat, bird

    var id: Self { self }

    var title: LocalizedStringResource {
        switch self {
        case .dog: "Dogs"
        case .cat: "Cats"
        case .bird: "Birds"
        }
    }
}

enum ProductCategory: CaseIterable, Identifiable, Hashable {
    case food, toys, accessories, grooming

    var id: Self { self }

    var title: LocalizedStringResource {
        switch self {
        case .food: "Food"
        case .toys: "Toys"
        case .accessories: "Accessories"
        case .grooming: "Grooming"
        }
    }

    var icon: Iconly {
        switch self {
        case .food: .bag
        case .toys: .heart
        case .accessories: .ticketStar
        case .grooming: .star
        }
    }
}

struct Product: Identifiable, Hashable {
    let id = UUID()
    let name: String
    let price: Decimal
    var originalPrice: Decimal?
    let rating: Double
    let sold: Int
    let symbol: String
    let tint: Color
    /// Foto del catálogo de assets; sin foto se usa el ícono `symbol`.
    var photo: String?
    var category: ProductCategory = .food
    var kinds: Set<PetKind> = []
    var details: LocalizedStringResource?
    var brand: String?

    // Igualdad por identidad: cada producto del catálogo es único.
    static func == (lhs: Product, rhs: Product) -> Bool { lhs.id == rhs.id }
    func hash(into hasher: inout Hasher) { hasher.combine(id) }

    var discountPercent: Int? {
        guard let originalPrice, originalPrice > price else { return nil }
        let ratio = (price / originalPrice) as NSDecimalNumber
        return Int((1 - ratio.doubleValue) * 100)
    }
}

enum ShopCatalog {
    static let deals = [
        Product(name: String(localized: "Premium adult dog food 15 kg"), price: 57.99, originalPrice: 79.99,
                rating: 4.8, sold: 1_240, symbol: "dog.fill", tint: .orange),
        Product(name: String(localized: "Clumping cat litter 10 kg"), price: 14.99, originalPrice: 20.99,
                rating: 4.7, sold: 860, symbol: "cat.fill", tint: .purple),
        Product(name: String(localized: "Durable rubber ball"), price: 3.99, originalPrice: 6.49,
                rating: 4.9, sold: 3_100, symbol: "tennisball.fill", tint: .green),
        Product(name: String(localized: "Medium orthopedic bed"), price: 35.99, originalPrice: 49.99,
                rating: 4.6, sold: 410, symbol: "bed.double.fill", tint: .blue),
    ]

    static let recommended = [
        Product(name: String(localized: "Flea shampoo 500 ml"), price: 8.99, rating: 4.5, sold: 720,
                symbol: "bubbles.and.sparkles.fill", tint: .teal),
        Product(name: String(localized: "Dental dog treats"), price: 5.99, originalPrice: 7.49,
                rating: 4.8, sold: 2_050, symbol: "carrot.fill", tint: .orange),
        Product(name: String(localized: "Mixed bird seed 2 kg"), price: 6.99, rating: 4.4, sold: 310,
                symbol: "bird.fill", tint: .yellow),
        Product(name: String(localized: "Brush & nail kit"), price: 11.49, originalPrice: 15.99,
                rating: 4.6, sold: 540, symbol: "scissors", tint: .pink),
    ]

    /// Catálogo de la tienda.
    static let products: [Product] = [
        Product(name: String(localized: "Adult dog kibble 15 kg"), price: 57.99, originalPrice: 69.99, rating: 4.8,
                sold: 1_240, symbol: "dog.fill", tint: .orange, photo: "shop-dog-food", category: .food,
                kinds: [.dog], details: "Complete nutrition with real chicken and rice for adult dogs of all sizes.",
                brand: "Nutripet"),
        Product(name: String(localized: "Bone-shaped biscuits"), price: 6.49, rating: 4.9, sold: 2_310,
                symbol: "dog.fill", tint: .orange, photo: "shop-biscuits", category: .food, kinds: [.dog],
                details: "Crunchy oven-baked treats that help keep teeth clean.", brand: "Happy Bites"),
        Product(name: String(localized: "Gourmet wet food, 12 pack"), price: 18.99, originalPrice: 22.99, rating: 4.7,
                sold: 860, symbol: "cat.fill", tint: .purple, photo: "shop-wet-food", category: .food, kinds: [.cat],
                details: "Tender salmon and tuna pâté with no artificial colors.", brand: "Purrfect"),
        Product(name: String(localized: "Millet seed mix 2 kg"), price: 7.99, rating: 4.6, sold: 410,
                symbol: "bird.fill", tint: .yellow, photo: "shop-seeds", category: .food, kinds: [.bird],
                details: "A natural blend of millet and seeds for parrots and parakeets.", brand: "Featherly"),
        Product(name: String(localized: "Heavy-duty rope toy"), price: 9.99, rating: 4.8, sold: 1_520,
                symbol: "pawprint.fill", tint: .brown, photo: "shop-rope", category: .toys, kinds: [.dog],
                details: "Thick cotton rope for tug of war and safe chewing.", brand: "Tuggo"),
        Product(name: String(localized: "Hand-knit plush buddy"), price: 12.99, rating: 4.7, sold: 330,
                symbol: "teddybear.fill", tint: .purple, photo: "shop-plush", category: .toys, kinds: [.dog],
                details: "A soft, hand-made crochet toy for gentle players.", brand: "Knitty Paws"),
        Product(name: String(localized: "Wooden cat wand"), price: 8.49, rating: 4.5, sold: 280,
                symbol: "cat.fill", tint: .yellow, photo: "shop-wood-toy", category: .toys, kinds: [.cat],
                details: "Natural wood toy that rolls and rattles to spark the hunting instinct.", brand: "Purrfect"),
        Product(name: String(localized: "Crochet kitty set"), price: 14.99, originalPrice: 18.99, rating: 4.9,
                sold: 190, symbol: "cat.fill", tint: .blue, photo: "shop-crochet-cats", category: .toys, kinds: [.cat],
                details: "Six hand-knit mice and kitties stuffed with catnip.", brand: "Knitty Paws"),
        Product(name: String(localized: "Adjustable nylon collar"), price: 11.99, rating: 4.6, sold: 740,
                symbol: "pawprint.fill", tint: .green, photo: "shop-collar", category: .accessories, kinds: [.dog],
                details: "Lightweight collar with a quick-release buckle and ID ring.", brand: "Walkies"),
        Product(name: String(localized: "Padded walking leash"), price: 15.99, rating: 4.7, sold: 520,
                symbol: "pawprint.fill", tint: .pink, photo: "shop-leash", category: .accessories, kinds: [.dog],
                details: "1.5 m leash with a padded handle for comfortable walks.", brand: "Walkies"),
        Product(name: String(localized: "Orthopedic dog bed"), price: 49.99, originalPrice: 64.99, rating: 4.8,
                sold: 410, symbol: "bed.double.fill", tint: .gray, photo: "shop-dog-bed", category: .accessories,
                kinds: [.dog], details: "Memory-foam bed with raised edges and a washable cover.", brand: "Snoozy"),
        Product(name: String(localized: "Cozy cat bed"), price: 29.99, rating: 4.7, sold: 360,
                symbol: "bed.double.fill", tint: .gray, photo: "shop-cat-bed", category: .accessories, kinds: [.cat],
                details: "Plush, round bed that keeps cats warm and relaxed.", brand: "Snoozy"),
        Product(name: String(localized: "Natural oat shampoo"), price: 13.49, rating: 4.6, sold: 690,
                symbol: "bubbles.and.sparkles.fill", tint: .teal, photo: "shop-shampoo", category: .grooming,
                kinds: [.dog, .cat], details: "Gentle oat formula for sensitive skin and a shiny coat.",
                brand: "Pure Coat"),
    ]

    static var bestSellers: [Product] {
        products.sorted { $0.sold > $1.sold }.prefix(5).map { $0 }
    }
}

/// Lo que ocupa una pantalla de la Tienda: dos artículos medianos, uno solo (si sobra) o una
/// colección grande que agrupa los artículos de una categoría.
enum ShopPage: Identifiable {
    case pair(Product, Product)
    case single(Product)
    case collection(ProductCategory, [Product])

    var id: String {
        switch self {
        case .pair(let first, _): "pair-\(first.id)"
        case .single(let product): "single-\(product.id)"
        case .collection(let category, _): "collection-\(category)"
        }
    }

    /// Artículos de dos en dos; con `collections`, cada dos pantallas va una colección de la
    /// siguiente categoría que tenga al menos 3 artículos.
    static func paginate(_ products: [Product], collections: Bool) -> [ShopPage] {
        var groups = collections
            ? ProductCategory.allCases.compactMap { category -> (ProductCategory, [Product])? in
                let items = products.filter { $0.category == category }
                return items.count >= 3 ? (category, items) : nil
            }
            : []
        var pages: [ShopPage] = []
        var pairsSinceCollection = 0
        var index = products.startIndex
        while index < products.endIndex {
            if index + 1 < products.endIndex {
                pages.append(.pair(products[index], products[index + 1]))
                index += 2
            } else {
                pages.append(.single(products[index]))
                index += 1
            }
            pairsSinceCollection += 1
            if pairsSinceCollection == 2, !groups.isEmpty {
                let (category, items) = groups.removeFirst()
                pages.append(.collection(category, items))
                pairsSinceCollection = 0
            }
        }
        pages += groups.map { .collection($0.0, $0.1) }
        return pages
    }
}
