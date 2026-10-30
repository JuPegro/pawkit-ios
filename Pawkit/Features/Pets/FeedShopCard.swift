import SwiftUI

struct FeedShopCard: View {
    let shop: FeedShop

    @State private var savedProducts: Set<UUID> = []

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                Text(verbatim: String(shop.name.prefix(1)))
                    .font(.headline.weight(.bold))
                    .foregroundStyle(.white)
                    .frame(width: 40, height: 40)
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

            Spacer(minLength: 0)

            HStack {
                Text("Shop all")
                    .font(.title3.bold())
                Spacer()
                IconlyImage(.arrowRight, size: 18)
                    .frame(width: 36, height: 36)
                    .background(Color(.secondarySystemFill), in: Circle())
            }
            .padding(.horizontal, 16)
        }
        .padding(.vertical, 14)
        .frame(maxHeight: .infinity, alignment: .top)
        .background(Color(.systemBackground))
        .cardStyle(cornerRadius: 28)
    }

    private func tile(for product: Product) -> some View {
        let isSaved = savedProducts.contains(product.id)
        return RoundedRectangle(cornerRadius: 22, style: .continuous)
            .fill(product.tint.opacity(0.12))
            .frame(width: 132, height: 132)
            .overlay {
                Image(systemName: product.symbol)
                    .font(.system(size: 46))
                    .foregroundStyle(product.tint)
            }
            .overlay(alignment: .topLeading) {
                Text(product.price.dollars)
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
                    IconlyImage(.heart, style: isSaved ? .bold : .light, size: 18)
                        .foregroundStyle(isSaved ? .pink : .white)
                        .frame(width: 34, height: 34)
                        .background(.black.opacity(0.2), in: Circle())
                }
                .buttonStyle(.plain)
                .padding(8)
                .accessibilityLabel(Text(isSaved ? "Saved" : "Save"))
                .sensoryFeedback(.selection, trigger: isSaved)
            }
    }
}
