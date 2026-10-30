import SwiftUI

/// Producto a pantalla completa, como las tarjetas del feed de Mascotas: la foto ocupa la
/// tarjeta, arriba nombre y marca con favorito, y abajo (sobre la parte desenfocada) el precio,
/// la calificación y el botón para agregar al carrito.
struct ProductFeedCard: View {
    let product: Product
    var onOpen: () -> Void = {}

    @Environment(CartStore.self) private var cart
    @State private var isSaved = false
    @State private var addedCount = 0

    private static let shape = RoundedRectangle(cornerRadius: 28, style: .continuous)

    var body: some View {
        GeometryReader { proxy in
            let blurStart = max(0.4, 1 - 190 / max(proxy.size.height, 1))
            ProductImage(product: product)
                .progressiveBlur(from: blurStart, maxRadius: 28)
                .overlay {
                    LinearGradient(stops: [
                        .init(color: .black.opacity(0), location: blurStart - 0.08),
                        .init(color: .black.opacity(0.55), location: 1),
                    ], startPoint: .top, endPoint: .bottom)
                    .allowsHitTesting(false)
                }
                .contentShape(Rectangle())
                .onTapGesture(perform: onOpen)
                .accessibilityAddTraits(.isButton)
                .overlay(alignment: .top) { header }
                .overlay(alignment: .bottom) { footer }
        }
        .clipShape(Self.shape)
        .cardStyle(in: Self.shape)
    }

    private var header: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 1) {
                Text(product.name)
                    .font(.system(size: 28, weight: .bold, design: .rounded))
                    .lineLimit(2)
                Group {
                    if let brand = product.brand {
                        Text("\(Text(verbatim: brand)) · \(Text(product.category.title))")
                    } else {
                        Text(product.category.title)
                    }
                }
                .font(.subheadline.weight(.medium))
                .opacity(0.85)
            }
            Spacer(minLength: 12)
            Button {
                withAnimation(.snappy) { isSaved.toggle() }
            } label: {
                IconlyImage(.heart, style: isSaved ? .bold : .light, size: 20)
                    .foregroundStyle(isSaved ? .pink : .white)
                    .frame(width: 42, height: 42)
                    .background(.white.opacity(0.25), in: Circle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Text(isSaved ? "Saved" : "Save"))
            .sensoryFeedback(.selection, trigger: isSaved)
        }
        .foregroundStyle(.white)
        .padding(16)
        .background(LinearGradient(colors: [.black.opacity(0.35), .clear], startPoint: .top, endPoint: .bottom)
            .allowsHitTesting(false))
    }

    private var footer: some View {
        HStack(alignment: .bottom) {
            VStack(alignment: .leading, spacing: 4) {
                if let discount = product.discountPercent {
                    Text(verbatim: "-\(discount)%")
                        .font(.caption.weight(.bold))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Theme.green, in: Capsule())
                }
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text(verbatim: product.price.dollars)
                        .font(.system(size: 28, weight: .bold, design: .rounded))
                    if let original = product.originalPrice {
                        Text(verbatim: original.dollars)
                            .font(.subheadline)
                            .strikethrough()
                            .opacity(0.7)
                    }
                }
                HStack(spacing: 4) {
                    IconlyImage(.star, style: .bold, size: 13)
                    Text(product.rating.formatted(.number.precision(.fractionLength(1))))
                        .fontWeight(.semibold)
                    Text("· \(product.sold.formatted(.number.notation(.compactName))) sold")
                        .opacity(0.85)
                }
                .font(.subheadline)
            }
            Spacer(minLength: 12)
            Button {
                cart.add(product)
                addedCount += 1
            } label: {
                Label("Add", systemImage: "plus")
                    .font(.headline)
                    .foregroundStyle(.black)
                    .padding(.horizontal, 18)
                    .frame(height: 44)
                    .background(.white, in: Capsule())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Text("Add to cart"))
            .sensoryFeedback(.increase, trigger: addedCount)
        }
        .foregroundStyle(.white)
        .padding(16)
    }
}
