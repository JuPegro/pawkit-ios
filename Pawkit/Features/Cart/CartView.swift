import SwiftUI

struct CartView: View {
    @Environment(CartStore.self) private var cart

    var body: some View {
        NavigationStack {
            Group {
                if cart.lines.isEmpty {
                    ContentUnavailableView(
                        "Tu carrito está vacío",
                        systemImage: "cart",
                        description: Text("Agrega productos desde la tienda.")
                    )
                } else {
                    List {
                        ForEach(cart.lines) { line in
                            HStack(spacing: 12) {
                                Image(systemName: line.product.symbol)
                                    .foregroundStyle(line.product.tint)
                                    .frame(width: 36)
                                VStack(alignment: .leading) {
                                    Text(line.product.name).lineLimit(1)
                                    Text(verbatim: "\(line.quantity) × \(line.product.price.pesos)")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                Spacer()
                                Text(line.subtotal.pesos).fontWeight(.semibold)
                            }
                        }
                        .onDelete(perform: cart.remove)

                        HStack {
                            Text("Total").font(.headline)
                            Spacer()
                            Text(cart.total.pesos)
                                .font(.headline)
                                .foregroundStyle(Theme.green)
                        }
                    }
                }
            }
            .reservesTabBarSpace()
            .navigationTitle("Carrito")
        }
    }
}

#Preview {
    CartView()
        .environment(CartStore())
}
