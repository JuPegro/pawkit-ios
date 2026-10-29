import Foundation
import Observation

struct CartLine: Identifiable, Hashable {
    let product: Product
    var quantity: Int

    var id: UUID { product.id }
    var subtotal: Decimal { product.price * Decimal(quantity) }
}

@Observable
final class CartStore {
    private(set) var lines: [CartLine] = []

    var itemCount: Int {
        lines.reduce(0) { $0 + $1.quantity }
    }

    var total: Decimal {
        lines.reduce(0) { $0 + $1.subtotal }
    }

    func add(_ product: Product) {
        if let index = lines.firstIndex(where: { $0.product.id == product.id }) {
            lines[index].quantity += 1
        } else {
            lines.append(CartLine(product: product, quantity: 1))
        }
    }

    func remove(atOffsets offsets: IndexSet) {
        lines.remove(atOffsets: offsets)
    }
}
