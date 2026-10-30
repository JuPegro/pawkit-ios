import SwiftUI

/// Detalle de un producto: foto grande, marca, calificación, descripción, cantidad y botón para
/// agregar al carrito.
struct ProductDetailView: View {
    let product: Product

    @Environment(CartStore.self) private var cart
    @Environment(RecentlyViewedStore.self) private var recentlyViewed
    @State private var quantity = 1
    @State private var isSaved = false
    @State private var addedCount = 0

    private var related: [Product] {
        ShopCatalog.products
            .filter { $0.id != product.id && ($0.category == product.category || !$0.kinds.isDisjoint(with: product.kinds)) }
            .prefix(6)
            .map { $0 }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                ProductImage(product: product)
                    .frame(height: 360)
                    .clipShape(RoundedRectangle(cornerRadius: 32, style: .continuous))
                    .cardStyle(cornerRadius: 32)
                    .padding(.horizontal, 16)

                VStack(alignment: .leading, spacing: 8) {
                    if let brand = product.brand {
                        Text(verbatim: brand.uppercased())
                            .font(.caption.weight(.bold))
                            .tracking(0.8)
                            .foregroundStyle(Theme.green)
                    }
                    Text(product.name)
                        .font(.system(size: 26, weight: .bold, design: .rounded))
                    HStack(spacing: 4) {
                        IconlyImage(.star, style: .bold, size: 14).foregroundStyle(.orange)
                        Text(product.rating.formatted(.number.precision(.fractionLength(1))))
                            .font(.subheadline.weight(.semibold))
                        Text("· \(product.sold.formatted(.number.notation(.compactName))) sold")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        Text(verbatim: product.price.dollars)
                            .font(.system(size: 30, weight: .bold, design: .rounded))
                            .foregroundStyle(Theme.greenDark)
                        if let original = product.originalPrice {
                            Text(verbatim: original.dollars)
                                .font(.headline)
                                .strikethrough()
                                .foregroundStyle(.secondary)
                        }
                        if let discount = product.discountPercent {
                            Text(verbatim: "-\(discount)%")
                                .font(.caption.weight(.bold))
                                .foregroundStyle(.white)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(Theme.green, in: Capsule())
                        }
                    }
                    .padding(.top, 4)
                }
                .padding(.horizontal, 20)

                if let details = product.details {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("About this product").font(.headline)
                        Text(details)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                        if !product.kinds.isEmpty {
                            HStack(spacing: 8) {
                                ForEach(PetKind.allCases.filter(product.kinds.contains)) { kind in
                                    Text(kind.title)
                                        .font(.caption.weight(.semibold))
                                        .padding(.horizontal, 10)
                                        .padding(.vertical, 6)
                                        .background(Color(.secondarySystemFill), in: Capsule())
                                }
                            }
                            .padding(.top, 4)
                        }
                    }
                    .padding(16)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color(.systemBackground))
                    .cardStyle(cornerRadius: 22)
                    .padding(.horizontal, 16)
                }

                if !related.isEmpty {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("You may also like")
                            .font(.title3.weight(.semibold))
                            .padding(.horizontal, 16)
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 12) {
                                ForEach(related) { item in
                                    NavigationLink(value: item) {
                                        ProductCard(product: item).frame(width: 160)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                            .padding(.vertical, 4)
                        }
                        .contentMargins(.horizontal, 16, for: .scrollContent)
                    }
                }
            }
            .padding(.top, 8)
            .padding(.bottom, 16)
        }
        .background(Color(.systemGroupedBackground))
        .safeAreaInset(edge: .bottom, spacing: 0) { purchaseBar }
        .reservesTabBarSpace()
        .navigationBarTitleDisplayMode(.inline)
        .navigationDestination(for: Product.self) { ProductDetailView(product: $0) }
        .onAppear { recentlyViewed.record(product) }
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    withAnimation(.snappy) { isSaved.toggle() }
                } label: {
                    IconlyImage(.heart, style: isSaved ? .bold : .light, size: 22)
                        .foregroundStyle(isSaved ? .pink : .primary)
                }
                .accessibilityLabel(Text(isSaved ? "Saved" : "Save"))
            }
        }
    }

    /// Cantidad y botón para agregar al carrito.
    private var purchaseBar: some View {
        HStack(spacing: 12) {
            HStack(spacing: 0) {
                stepButton("minus") { quantity = max(1, quantity - 1) }
                    .disabled(quantity == 1)
                Text(verbatim: "\(quantity)")
                    .font(.headline.monospacedDigit())
                    .frame(minWidth: 28)
                stepButton("plus") { quantity = min(20, quantity + 1) }
            }
            .padding(4)
            .background(Color(.systemBackground))
            .cardStyle(in: Capsule())

            Button {
                for _ in 0..<quantity { cart.add(product) }
                addedCount += 1
                quantity = 1
            } label: {
                Text("Add to cart · \((product.price * Decimal(quantity)).dollars)")
                    .font(.headline)
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .frame(height: 52)
                    .background(Theme.green, in: Capsule())
            }
            .buttonStyle(.plain)
            .sensoryFeedback(.success, trigger: addedCount)
        }
        .padding(.horizontal, 16)
        .padding(.top, 14)
        .padding(.bottom, 8)
        .background {
            // El contenido se desvanece al pasar por debajo de la barra de compra.
            LinearGradient(stops: [
                .init(color: Color(.systemGroupedBackground).opacity(0), location: 0),
                .init(color: Color(.systemGroupedBackground), location: 0.35),
            ], startPoint: .top, endPoint: .bottom)
            .padding(.bottom, -PawkitTabBar.height - 40)
        }
    }

    private func stepButton(_ symbol: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.subheadline.weight(.bold))
                .frame(width: 40, height: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}
