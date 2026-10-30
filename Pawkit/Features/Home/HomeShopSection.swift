import SwiftUI

/// Productos de la tienda dentro del Inicio. Se filtran con los chips y el buscador de arriba.
struct HomeShopSection: View {
    let products: [Product]
    var showsBestSellers = true
    var onOpen: (Product) -> Void

    private let columns = [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)]

    var body: some View {
        VStack(alignment: .leading, spacing: 22) {
            if showsBestSellers { bestSellers }
            catalog
        }
    }

    private var bestSellers: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionTitle("Best sellers")
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(ShopCatalog.bestSellers) { product in
                        ProductCard(product: product) { onOpen(product) }
                            .frame(width: 170)
                    }
                }
                .padding(.vertical, 4)
            }
            .contentMargins(.horizontal, 16, for: .scrollContent)
        }
    }

    private var catalog: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionTitle("Products", trailing: Text("\(products.count) items"))
            LazyVGrid(columns: columns, spacing: 14) {
                ForEach(products) { product in
                    ProductCard(product: product) { onOpen(product) }
                }
            }
            .padding(.horizontal, 16)
        }
    }

    private func sectionTitle(_ title: LocalizedStringKey, trailing: Text? = nil) -> some View {
        HStack(alignment: .firstTextBaseline) {
            Text(title).font(.title3.weight(.semibold))
            Spacer()
            trailing?
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .padding(.horizontal, 16)
    }
}

/// Tarjeta de producto: foto, descuento, favorito, nombre, calificación, precio y botón de agregar.
struct ProductCard: View {
    let product: Product
    var onOpen: () -> Void = {}

    @Environment(CartStore.self) private var cart
    @State private var isSaved = false
    @State private var addedCount = 0

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            ProductImage(product: product)
                .aspectRatio(1, contentMode: .fit)
                .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                .overlay(alignment: .topLeading) {
                    if let discount = product.discountPercent {
                        Text(verbatim: "-\(discount)%")
                            .font(.caption.weight(.bold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(Theme.green, in: Capsule())
                            .padding(8)
                    }
                }
                .overlay(alignment: .topTrailing) {
                    Button {
                        withAnimation(.snappy) { isSaved.toggle() }
                    } label: {
                        IconlyImage(.heart, style: isSaved ? .bold : .light, size: 16)
                            .foregroundStyle(isSaved ? .pink : .primary)
                            .frame(width: 32, height: 32)
                            .background(.white.opacity(0.9), in: Circle())
                    }
                    .buttonStyle(.plain)
                    .padding(8)
                    .accessibilityLabel(Text(isSaved ? "Saved" : "Save"))
                    .sensoryFeedback(.selection, trigger: isSaved)
                }

            VStack(alignment: .leading, spacing: 4) {
                Text(product.name)
                    .font(.subheadline.weight(.semibold))
                    .lineLimit(2, reservesSpace: true)
                HStack(spacing: 3) {
                    IconlyImage(.star, style: .bold, size: 12).foregroundStyle(.orange)
                    Text(product.rating.formatted(.number.precision(.fractionLength(1))))
                        .font(.caption.weight(.semibold))
                    Text("· \(product.sold.formatted(.number.notation(.compactName))) sold")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
                HStack(alignment: .center) {
                    VStack(alignment: .leading, spacing: 0) {
                        Text(verbatim: product.price.dollars)
                            .font(.headline)
                        if let original = product.originalPrice {
                            Text(verbatim: original.dollars)
                                .font(.caption)
                                .strikethrough()
                                .foregroundStyle(.secondary)
                        }
                    }
                    Spacer(minLength: 4)
                    Button {
                        cart.add(product)
                        addedCount += 1
                    } label: {
                        Image(systemName: "plus")
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(.white)
                            .frame(width: 34, height: 34)
                            .background(Theme.green, in: Circle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(Text("Add to cart"))
                    .sensoryFeedback(.increase, trigger: addedCount)
                }
            }
            .padding(.horizontal, 4)
            .padding(.bottom, 4)
        }
        .padding(8)
        .background(Color(.systemBackground))
        .cardStyle(cornerRadius: 24)
        .contentShape(RoundedRectangle(cornerRadius: 24))
        .onTapGesture(perform: onOpen)
    }
}

/// Foto del producto o, si no tiene, su ícono sobre un fondo de color.
struct ProductImage: View {
    let product: Product

    var body: some View {
        Color.clear
            .overlay {
                if let photo = product.photo {
                    // Sin toque: la foto rellena más allá del recuadro y taparía lo de alrededor.
                    Image(photo).resizable().scaledToFill().allowsHitTesting(false)
                } else {
                    ZStack {
                        product.tint.opacity(0.12)
                        Image(systemName: product.symbol)
                            .font(.system(size: 44))
                            .foregroundStyle(product.tint)
                    }
                }
            }
            .clipped()
    }
}

#Preview {
    ScrollView { HomeShopSection(products: ShopCatalog.products) { _ in } }
        .environment(CartStore())
}
