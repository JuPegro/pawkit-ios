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
    case explore = "Explorar"
    case sale = "Ofertas 11.11"
    case dogs = "Perros"
    case cats = "Gatos"
    case birds = "Aves"
    case health = "Salud"
    case toys = "Juguetes"

    var id: String { rawValue }
}

enum ShopCatalog {
    static let coupons = [
        Coupon(discount: 300, minimumOrder: 1_500),
        Coupon(discount: 600, minimumOrder: 3_000),
        Coupon(discount: 1_200, minimumOrder: 6_000),
        Coupon(discount: 2_000, minimumOrder: 10_000),
    ]

    static let deals = [
        Product(name: "Alimento premium para perro adulto 15 kg", price: 3_450, originalPrice: 4_900,
                rating: 4.8, sold: 1_240, symbol: "dog.fill", tint: .orange),
        Product(name: "Arena aglomerante para gato 10 kg", price: 899, originalPrice: 1_250,
                rating: 4.7, sold: 860, symbol: "cat.fill", tint: .purple),
        Product(name: "Pelota de goma resistente", price: 249, originalPrice: 399,
                rating: 4.9, sold: 3_100, symbol: "tennisball.fill", tint: .green),
        Product(name: "Cama ortopédica mediana", price: 2_150, originalPrice: 2_990,
                rating: 4.6, sold: 410, symbol: "bed.double.fill", tint: .blue),
    ]

    static let recommended = [
        Product(name: "Champú antipulgas 500 ml", price: 549, rating: 4.5, sold: 720,
                symbol: "bubbles.and.sparkles.fill", tint: .teal),
        Product(name: "Snacks dentales para perro", price: 375, originalPrice: 450,
                rating: 4.8, sold: 2_050, symbol: "carrot.fill", tint: .orange),
        Product(name: "Semillas mixtas para aves 2 kg", price: 420, rating: 4.4, sold: 310,
                symbol: "bird.fill", tint: .yellow),
        Product(name: "Kit de cepillado y uñas", price: 690, originalPrice: 950,
                rating: 4.6, sold: 540, symbol: "scissors", tint: .pink),
    ]
}
