import SwiftUI

struct FeedShopCard: View {
    let shop: FeedShop

    @State private var savedProducts: Set<UUID> = []

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack(spacing: 12) {
                Text(verbatim: String(shop.name.prefix(1)))
                    .font(.title2.weight(.bold))
                    .foregroundStyle(.white)
                    .frame(width: 48, height: 48)
                    .background(Theme.green.gradient, in: Circle())
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: shop.name)
                        .font(.headline)
                    HStack(spacing: 4) {
                        Text(shop.rating.formatted(.number.precision(.fractionLength(1))))
                        IconlyImage(.star, style: .bold, size: 13)
                        Text(verbatim: "(\(shop.reviews.formatted(.number.notation(.compactName))))")
                    }
                    .font(.subheadline)
                }
                Spacer()
                Image(systemName: "ellipsis")
                    .font(.headline)
            }
            .padding(.horizontal, 16)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(shop.products) { product in
                        tile(for: product)
                    }
                }
            }
            .contentMargins(.horizontal, 16, for: .scrollContent)

            HStack {
                Text("Shop all")
                    .font(.title2.bold())
                Spacer()
                IconlyImage(.arrowRight, size: 22)
                    .frame(width: 44, height: 44)
                    .background(Color(.secondarySystemFill), in: Circle())
            }
            .padding(.horizontal, 16)
        }
        .padding(.vertical, 16)
        .background(Color(.systemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
        .shadow(color: .black.opacity(0.06), radius: 10, y: 4)
    }

    private func tile(for product: Product) -> some View {
        let isSaved = savedProducts.contains(product.id)
        return RoundedRectangle(cornerRadius: 22, style: .continuous)
            .fill(product.tint.opacity(0.12))
            .frame(width: 160, height: 160)
            .overlay {
                Image(systemName: product.symbol)
                    .font(.system(size: 56))
                    .foregroundStyle(product.tint)
            }
            .overlay(alignment: .topLeading) {
                Text(product.price.pesos)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(.black.opacity(0.25), in: Capsule())
                    .padding(10)
            }
            .overlay(alignment: .bottomTrailing) {
                Button {
                    withAnimation(.snappy) {
                        if isSaved { savedProducts.remove(product.id) } else { savedProducts.insert(product.id) }
                    }
                } label: {
                    IconlyImage(.heart, style: isSaved ? .bold : .light, size: 22)
                        .foregroundStyle(isSaved ? .pink : .white)
                        .frame(width: 42, height: 42)
                        .background(.black.opacity(0.2), in: Circle())
                }
                .buttonStyle(.plain)
                .padding(10)
                .accessibilityLabel(Text(isSaved ? "Saved" : "Save"))
                .sensoryFeedback(.selection, trigger: isSaved)
            }
    }
}
