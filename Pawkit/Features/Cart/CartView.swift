import SwiftUI

struct CartView: View {
    @Environment(CartStore.self) private var cart

    var body: some View {
        NavigationStack {
            Group {
                if cart.lines.isEmpty {
                    ContentUnavailableView(
                        "Your cart is empty",
                        systemImage: "cart",
                        description: Text("Add products from the shop.")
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
                                    Text(verbatim: "\(line.quantity) × \(line.product.price.dollars)")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                Spacer()
                                Text(line.subtotal.dollars).fontWeight(.semibold)
                            }
                        }
                        .onDelete(perform: cart.remove)

                        HStack {
                            Text("Total").font(.headline)
                            Spacer()
                            Text(cart.total.dollars)
                                .font(.headline)
                                .foregroundStyle(Theme.green)
                        }
                    }
                }
            }
            .reservesTabBarSpace()
            .navigationTitle("Cart")
            .tabBarRoot()
        }
    }
}

#Preview {
    CartView()
        .environment(CartStore())
}
