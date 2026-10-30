import SwiftUI

/// Artículo mediano (dos por pantalla), como las tarjetas medianas de Mascotas: la foto de
/// fondo, nombre y marca arriba con favorito, y abajo precio, calificación y agregar al carrito.
struct ProductMediumCard: View {
    let product: Product
    var onOpen: () -> Void = {}

    @Environment(CartStore.self) private var cart
    @State private var isSaved = false
    @State private var addedCount = 0

    private static let blurHeight: CGFloat = 110

    var body: some View {
        GeometryReader { proxy in
            let blurStart = max(0.3, 1 - Self.blurHeight / max(proxy.size.height, 1))
            ProductImage(product: product)
                .progressiveBlur(from: blurStart, maxRadius: 24)
                .overlay {
                    LinearGradient(stops: [
                        .init(color: .black.opacity(0.35), location: 0),
                        .init(color: .clear, location: 0.3),
                        .init(color: .clear, location: blurStart - 0.1),
                        .init(color: .black.opacity(0.55), location: 1),
                    ], startPoint: .top, endPoint: .bottom)
                    .allowsHitTesting(false)
                }
                .overlay(alignment: .topLeading) { header }
                .overlay(alignment: .bottomLeading) { footer }
                .contentShape(Rectangle())
                .onTapGesture(perform: onOpen)
        }
        .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
        .cardStyle(cornerRadius: 28)
        .accessibilityElement(children: .contain)
        .accessibilityAddTraits(.isButton)
    }

    private var header: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 1) {
                Text(product.name)
                    .font(.system(size: 24, weight: .bold, design: .rounded))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                Group {
                    if let brand = product.brand {
                        Text("\(Text(verbatim: brand)) · \(Text(product.category.title))")
                    } else {
                        Text(product.category.title)
                    }
                }
                .font(.subheadline.weight(.medium))
                .opacity(0.85)
                .lineLimit(1)
            }
            Spacer(minLength: 8)
            Button {
                withAnimation(.snappy) { isSaved.toggle() }
            } label: {
                IconlyImage(.heart, style: isSaved ? .bold : .light, size: 20)
                    .foregroundStyle(isSaved ? .pink : .white)
                    .frame(width: 40, height: 40)
                    .background(.white.opacity(0.12), in: Circle())
                    .overlay(Circle().strokeBorder(.white.opacity(0.7), lineWidth: 1))
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Text(isSaved ? "Saved" : "Save"))
            .sensoryFeedback(.selection, trigger: isSaved)
        }
        .foregroundStyle(.white)
        .padding(16)
    }

    private var footer: some View {
        HStack(spacing: 8) {
            Text(verbatim: product.price.dollars)
                .font(.system(size: 22, weight: .bold, design: .rounded))
            if let discount = product.discountPercent {
                pill(Text(verbatim: "-\(discount)%"))
            }
            pill(Text("\(Image(systemName: "star.fill")) \(product.rating.formatted(.number.precision(.fractionLength(1))))"))
            Spacer(minLength: 8)
            Button {
                cart.add(product)
                addedCount += 1
            } label: {
                Image(systemName: "plus")
                    .font(.headline)
                    .foregroundStyle(.black)
                    .frame(width: 40, height: 40)
                    .background(.white, in: Circle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Text("Add to cart"))
            .sensoryFeedback(.increase, trigger: addedCount)
        }
        .font(.footnote.weight(.semibold))
        .foregroundStyle(.white)
        .padding(16)
    }

    private func pill(_ text: Text) -> some View {
        text
            .lineLimit(1)
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(.white.opacity(0.1), in: Capsule())
            .overlay(Capsule().strokeBorder(.white.opacity(0.6), lineWidth: 1))
    }
}

/// Colección grande de una categoría, como la tarjeta con tira del feed de Mascotas: la foto de
/// un artículo de fondo y abajo las miniaturas de los demás. La flecha filtra por la categoría.
struct ProductCollectionCard: View {
    let category: ProductCategory
    let products: [Product]
    var onOpen: (Product) -> Void = { _ in }
    var onShowAll: () -> Void = {}

    var body: some View {
        Color.clear
            .overlay {
                if let cover = products.first { ProductImage(product: cover) }
            }
            .overlay {
                LinearGradient(stops: [
                    .init(color: .black.opacity(0.35), location: 0),
                    .init(color: .clear, location: 0.25),
                    .init(color: .clear, location: 0.45),
                    .init(color: .black.opacity(0.65), location: 1),
                ], startPoint: .top, endPoint: .bottom)
                .allowsHitTesting(false)
            }
            .overlay(alignment: .topLeading) { header }
            .overlay(alignment: .bottom) { footer }
            .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
            .cardStyle(cornerRadius: 28)
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 1) {
            Text("Collection")
                .font(.caption.weight(.bold))
                .textCase(.uppercase)
                .tracking(0.6)
                .opacity(0.85)
            Text(category.title)
                .font(.system(size: 28, weight: .bold, design: .rounded))
            Text("\(products.count) items")
                .font(.subheadline.weight(.medium))
                .opacity(0.85)
        }
        .foregroundStyle(.white)
        .padding(16)
    }

    private var footer: some View {
        VStack(alignment: .leading, spacing: 14) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(products) { product in
                        Button { onOpen(product) } label: { tile(product) }
                            .buttonStyle(.plain)
                            .accessibilityLabel(Text(product.name))
                    }
                }
            }
            .contentMargins(.horizontal, 16, for: .scrollContent)

            HStack {
                Text("Shop \(Text(category.title))")
                    .font(.system(size: 28, weight: .bold, design: .rounded))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                Spacer(minLength: 12)
                Button(action: onShowAll) {
                    IconlyImage(.arrowRight, size: 22)
                        .frame(width: 48, height: 48)
                        .background(.white.opacity(0.25), in: Circle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Text("See all"))
            }
            .foregroundStyle(.white)
            .padding(.horizontal, 20)
        }
        .padding(.bottom, 20)
    }

    private func tile(_ product: Product) -> some View {
        ProductImage(product: product)
            .frame(width: 150, height: 150)
            .overlay(alignment: .bottomLeading) {
                Text(verbatim: product.price.dollars)
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(.black.opacity(0.45), in: Capsule())
                    .padding(8)
            }
            .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 24, style: .continuous).strokeBorder(.white.opacity(0.7), lineWidth: 1))
            .contentShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
    }
}
