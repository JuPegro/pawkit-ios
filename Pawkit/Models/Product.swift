import SwiftUI

struct Product: Identifiable, Hashable {
    let id = UUID()
    let name: String
    let price: Decimal
    var originalPrice: Decimal?
    let rating: Double
    let sold: Int
    let symbol: String
    let tint: Color

    var discountPercent: Int? {
        guard let originalPrice, originalPrice > price else { return nil }
        let ratio = (price / originalPrice) as NSDecimalNumber
        return Int((1 - ratio.doubleValue) * 100)
    }
}

struct Coupon: Identifiable, Hashable {
    let id = UUID()
    let discount: Decimal
    let minimumOrder: Decimal
}

enum ShopCategory: String, CaseIterable, Identifiable {
    case explore, sale, dogs, cats, birds, health, toys

    var id: String { rawValue }

    var title: LocalizedStringResource {
        switch self {
        case .explore: "Explore"
        case .sale: "11.11 Sale"
        case .dogs: "Dogs"
        case .cats: "Cats"
        case .birds: "Birds"
        case .health: "Health"
        case .toys: "Toys"
        }
    }
}

enum ShopCatalog {
    static let coupons = [
        Coupon(discount: 300, minimumOrder: 1_500),
        Coupon(discount: 600, minimumOrder: 3_000),
        Coupon(discount: 1_200, minimumOrder: 6_000),
        Coupon(discount: 2_000, minimumOrder: 10_000),
    ]

    static let deals = [
        Product(name: String(localized: "Premium adult dog food 15 kg"), price: 3_450, originalPrice: 4_900,
                rating: 4.8, sold: 1_240, symbol: "dog.fill", tint: .orange),
        Product(name: String(localized: "Clumping cat litter 10 kg"), price: 899, originalPrice: 1_250,
                rating: 4.7, sold: 860, symbol: "cat.fill", tint: .purple),
        Product(name: String(localized: "Durable rubber ball"), price: 249, originalPrice: 399,
                rating: 4.9, sold: 3_100, symbol: "tennisball.fill", tint: .green),
        Product(name: String(localized: "Medium orthopedic bed"), price: 2_150, originalPrice: 2_990,
                rating: 4.6, sold: 410, symbol: "bed.double.fill", tint: .blue),
    ]

    static let recommended = [
        Product(name: String(localized: "Flea shampoo 500 ml"), price: 549, rating: 4.5, sold: 720,
                symbol: "bubbles.and.sparkles.fill", tint: .teal),
        Product(name: String(localized: "Dental dog treats"), price: 375, originalPrice: 450,
                rating: 4.8, sold: 2_050, symbol: "carrot.fill", tint: .orange),
        Product(name: String(localized: "Mixed bird seed 2 kg"), price: 420, rating: 4.4, sold: 310,
                symbol: "bird.fill", tint: .yellow),
        Product(name: String(localized: "Brush & nail kit"), price: 690, originalPrice: 950,
                rating: 4.6, sold: 540, symbol: "scissors", tint: .pink),
    ]

    /// Lo básico para recibir una cotorra en casa.
    static let parrotKit = [
        Product(name: String(localized: "Large parrot cage"), price: 8_900, originalPrice: 10_500,
                rating: 4.7, sold: 120, symbol: "bird.fill", tint: .green),
        Product(name: String(localized: "Seed & pellet mix 2 kg"), price: 950,
                rating: 4.8, sold: 640, symbol: "leaf.fill", tint: .orange),
        Product(name: String(localized: "Natural wood perch"), price: 650,
                rating: 4.6, sold: 210, symbol: "tree.fill", tint: .brown),
        Product(name: String(localized: "Foraging toy"), price: 480, originalPrice: 600,
                rating: 4.5, sold: 330, symbol: "puzzlepiece.fill", tint: .teal),
    ]
}
