import SwiftUI

/// Sección de tienda dentro del Inicio: filtros por mascota, promoción, más vendidos y catálogo.
struct HomeShopSection: View {
    var onOpen: (Product) -> Void

    @State private var kind: PetKind?
    @State private var category: ProductCategory?

    private let columns = [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)]

    private var filtered: [Product] {
        ShopCatalog.products.filter { product in
            (kind.map { product.kinds.contains($0) } ?? true)
                && (category.map { product.category == $0 } ?? true)
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            sectionTitle("Shop for your pet")
            kindFilter
            ShopPromo()
            if kind == nil && category == nil { bestSellers }
            catalog
        }
    }

    private var kindFilter: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                chip(Text("All"), isSelected: kind == nil) { kind = nil }
                ForEach(PetKind.allCases) { item in
                    chip(Text(item.title), isSelected: kind == item) { kind = kind == item ? nil : item }
                }
            }
            .padding(.vertical, 4)
        }
        .contentMargins(.horizontal, 16, for: .scrollContent)
    }

    private var categoryFilter: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(ProductCategory.allCases) { item in
                    chip(Text(item.title), isSelected: category == item, small: true) {
                        category = category == item ? nil : item
                    }
                }
            }
            .padding(.vertical, 4)
        }
        .contentMargins(.horizontal, 16, for: .scrollContent)
    }

    private func chip(_ title: Text, isSelected: Bool, small: Bool = false, action: @escaping () -> Void) -> some View {
        Button {
            withAnimation(.snappy) { action() }
        } label: {
            title
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(isSelected ? .white : .primary)
                .padding(.horizontal, 18)
                .frame(height: small ? 36 : 42)
                .background(isSelected ? Theme.green : Color(.systemBackground))
                .cardStyle(in: Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .sensoryFeedback(.selection, trigger: isSelected)
    }

    private var bestSellers: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionTitle("Best sellers", small: true)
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
            sectionTitle("All products", small: true, trailing: Text("\(filtered.count) items"))
            categoryFilter
            LazyVGrid(columns: columns, spacing: 14) {
                ForEach(filtered) { product in
                    ProductCard(product: product) { onOpen(product) }
                }
            }
            .padding(.horizontal, 16)
        }
    }

    private func sectionTitle(_ title: LocalizedStringKey, small: Bool = false, trailing: Text? = nil) -> some View {
        HStack(alignment: .firstTextBaseline) {
            Text(title).font(small ? .headline : .title3.weight(.semibold))
            Spacer()
            trailing?
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .padding(.horizontal, 16)
    }
}

/// Banner de promoción de la tienda.
private struct ShopPromo: View {
    var body: some View {
        HStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 6) {
                Text("Free shipping")
                    .font(.system(size: 24, weight: .heavy, design: .rounded))
                Text("On orders over $35")
                    .font(.subheadline)
                    .opacity(0.9)
                Text("Shop now")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.greenDark)
                    .padding(.horizontal, 16)
                    .frame(height: 36)
                    .background(.white, in: Capsule())
                    .padding(.top, 6)
            }
            .foregroundStyle(.white)
            .padding(20)
            Spacer(minLength: 0)
        }
        .frame(height: 170)
        .background {
            ZStack(alignment: .trailing) {
                LinearGradient(colors: [Theme.green, Theme.greenDark], startPoint: .topLeading, endPoint: .bottomTrailing)
                Color.clear
                    .frame(width: 170)
                    .overlay { Image("shop-dog-food").resizable().scaledToFill() }
                    .clipped()
                    .mask(LinearGradient(colors: [.clear, .black, .black], startPoint: .leading, endPoint: .trailing))
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
        .cardStyle(cornerRadius: 28)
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
                    Image(photo).resizable().scaledToFill()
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
    ScrollView { HomeShopSection { _ in } }
        .environment(CartStore())
}
