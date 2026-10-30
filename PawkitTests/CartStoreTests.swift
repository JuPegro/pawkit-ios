import Foundation
import Testing
@testable import Pawkit

struct CartStoreTests {
    private let ball = Product(name: "Pelota", price: 250, rating: 5, sold: 0, symbol: "tennisball.fill", tint: .green)
    private let food = Product(name: "Alimento", price: 1_000, rating: 5, sold: 0, symbol: "dog.fill", tint: .orange)

    @Test func addingSameProductIncreasesQuantity() {
        let cart = CartStore()
        cart.add(ball)
        cart.add(ball)
        cart.add(food)

        #expect(cart.lines.count == 2)
        #expect(cart.itemCount == 3)
        #expect(cart.total == 1_500)
    }

    @Test func discountPercentIsRoundedDown() {
        let product = Product(name: "Cama", price: 2_150, originalPrice: 2_990, rating: 5, sold: 0,
                              symbol: "bed.double.fill", tint: .blue)
        #expect(product.discountPercent == 28)
        #expect(ball.discountPercent == nil)
    }
}

struct RecentlyViewedStoreTests {
    @Test func newestFirstWithoutDuplicates() {
        let store = RecentlyViewedStore(limit: 2)
        let products = ShopCatalog.products
        store.record(products[0])
        store.record(products[1])
        store.record(products[0])
        #expect(store.products.map(\.id) == [products[0].id, products[1].id])
        store.record(products[2])
        #expect(store.products.map(\.id) == [products[2].id, products[0].id])
    }
}

struct ShopPageTests {
    @Test func pairsWithACollectionEveryTwoScreens() {
        let pages = ShopPage.paginate(ShopCatalog.products, collections: true)
        let kinds = pages.map { page -> String in
            switch page {
            case .pair: "pair"
            case .single: "single"
            case .collection: "collection"
            }
        }
        #expect(kinds.prefix(3) == ["pair", "pair", "collection"])
        let shown = pages.reduce(0) { count, page in
            switch page {
            case .pair: count + 2
            case .single: count + 1
            case .collection: count
            }
        }
        #expect(shown == ShopCatalog.products.count)
        #expect(!ShopPage.paginate(ShopCatalog.products, collections: false).contains {
            if case .collection = $0 { true } else { false }
        })
    }
}
