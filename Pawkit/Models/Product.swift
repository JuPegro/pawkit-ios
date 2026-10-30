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
}
