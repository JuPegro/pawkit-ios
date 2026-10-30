import Foundation
import Observation

/// Productos abiertos recientemente (solo durante la sesión), del más nuevo al más viejo.
@Observable
final class RecentlyViewedStore {
    private(set) var products: [Product] = []
    let limit: Int

    init(limit: Int = 10) {
        self.limit = limit
    }

    func record(_ product: Product) {
        products.removeAll { $0.id == product.id }
        products.insert(product, at: 0)
        if products.count > limit { products.removeLast(products.count - limit) }
    }
}
