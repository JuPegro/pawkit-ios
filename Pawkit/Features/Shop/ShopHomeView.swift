import SwiftUI

struct ShopHomeView: View {
    @State private var searchText = ""
    @State private var selectedCategory: ShopCategory = .explore
    @State private var showsPerk = true

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 22) {
                    PromoBanner(coupons: ShopCatalog.coupons)
                    SavingsStrip()
                    QuickActionsRow()
                    ProductCarousel(title: "Ofertas del día", badge: "3 por RD$499", products: ShopCatalog.deals)
                    ProductGrid(title: "Recomendado para ti", products: ShopCatalog.recommended)
                }
                .padding(.bottom, 24)
            }
            .background(Color(.systemBackground))
            .safeAreaInset(edge: .top, spacing: 0) {
                ShopHeader(searchText: $searchText, selectedCategory: $selectedCategory)
            }
            .safeAreaInset(edge: .bottom) {
                if showsPerk {
                    PerkBanner { withAnimation(.snappy) { showsPerk = false } }
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
            .reservesTabBarSpace()
            .toolbar(.hidden, for: .navigationBar)
        }
    }
}

// MARK: - Header

private struct ShopHeader: View {
    @Binding var searchText: String
    @Binding var selectedCategory: ShopCategory

    var body: some View {
        VStack(spacing: 12) {
            HStack(spacing: 10) {
                HStack(spacing: 6) {
                    IconlyImage(.paw, style: .bold, size: 28)
                    Text(verbatim: "Pawkit").font(.title2.weight(.heavy))
                }
                .foregroundStyle(.white)
                Spacer()
                HStack(spacing: 4) {
                    IconlyImage(.location, style: .bold, size: 16)
                        .foregroundStyle(Theme.green)
                    Text(verbatim: "Santo Domingo")
                }
                .font(.caption.weight(.semibold))
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(.white, in: Capsule())
                .foregroundStyle(.primary)
                IconlyImage(.notification, size: 26)
                    .foregroundStyle(.white)
                    .overlay(alignment: .topTrailing) {
                        Text(verbatim: "3")
                            .font(.caption2.bold())
                            .foregroundStyle(Theme.green)
                            .padding(4)
                            .background(.white, in: Circle())
                            .offset(x: 8, y: -8)
                    }
            }

            HStack(spacing: 10) {
                IconlyImage(.camera, size: 22)
                    .foregroundStyle(.secondary)
                Divider().frame(height: 20)
                TextField("Alimento para perros", text: $searchText)
                    .submitLabel(.search)
                Button {} label: {
                    IconlyImage(.search, size: 20)
                        .foregroundStyle(.white)
                        .padding(.horizontal, 18)
                        .padding(.vertical, 8)
                        .background(Theme.greenDark, in: Capsule())
                }
            }
            .padding(.leading, 14)
            .padding(4)
            .background(.white, in: Capsule())

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 22) {
                    ForEach(ShopCategory.allCases) { category in
                        Button { selectedCategory = category } label: {
                            Text(category.title)
                                .font(.headline)
                                .foregroundStyle(category == .sale ? Theme.highlight : .white)
                                .padding(.bottom, 8)
                                .overlay(alignment: .bottom) {
                                    if category == selectedCategory {
                                        Capsule().fill(.white).frame(height: 3)
                                    }
                                }
                        }
                    }
                }
            }
        }
        .padding(.horizontal)
        .padding(.top, 4)
        .background(Theme.green.ignoresSafeArea(edges: .top))
    }
}

// MARK: - Promo

private struct PromoBanner: View {
    let coupons: [Coupon]
    @State private var claimed = false

    private var total: Decimal {
        coupons.reduce(0) { $0 + $1.discount }
    }

    var body: some View {
        VStack(spacing: 14) {
            VStack(spacing: 0) {
                Text("La venta empieza: 1 nov, 00:00")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.white.opacity(0.9))
                HStack(alignment: .center, spacing: 6) {
                    Text("HASTA")
                        .font(.caption.weight(.heavy))
                    .foregroundStyle(.white)
                    Text(verbatim: "50%")
                        .foregroundStyle(Theme.highlight)
                    Text("OFF")
                        .foregroundStyle(.white)
                }
                .font(.system(size: 54, weight: .black))
            }

            VStack(spacing: 12) {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(coupons) { CouponCard(coupon: $0, claimed: claimed) }
                    }
                }
                Button {
                    withAnimation(.snappy) { claimed = true }
                } label: {
                    (claimed ? Text("¡Cupones reclamados!") : Text("Reclamar todos: \(total.pesos)"))
                        .font(.headline)
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(claimed ? Theme.greenDark : Theme.green, in: Capsule())
                }
                .disabled(claimed)
                .sensoryFeedback(.success, trigger: claimed)
            }
            .padding(12)
            .background(Theme.greenLight, in: RoundedRectangle(cornerRadius: 16))
            .padding(.horizontal)
        }
        .padding(.top, 16)
        .background {
            ZStack {
                LinearGradient(colors: [Theme.green, Theme.green.opacity(0.55), Color(.systemBackground)],
                               startPoint: .top, endPoint: .bottom)
                Image(systemName: "pawprint.fill")
                    .font(.system(size: 120))
                    .foregroundStyle(.white.opacity(0.12))
                    .rotationEffect(.degrees(-20))
                    .offset(x: 150, y: -40)
                Image(systemName: "pawprint.fill")
                    .font(.system(size: 70))
                    .foregroundStyle(.white.opacity(0.1))
                    .rotationEffect(.degrees(15))
                    .offset(x: -150, y: -70)
            }
        }
    }
}

private struct CouponCard: View {
    let coupon: Coupon
    let claimed: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text(coupon.discount.pesos)
                    .font(.headline.weight(.heavy))
                Text("OFF")
                    .font(.caption.weight(.bold))
            }
            .foregroundStyle(Theme.green)
            Text("pedidos \(coupon.minimumOrder.pesos)+")
                .font(.caption)
                .foregroundStyle(Theme.green.opacity(0.8))
        }
        .fixedSize()
        .padding(10)
        .frame(minWidth: 120, alignment: .leading)
        .background(.white, in: RoundedRectangle(cornerRadius: 10))
        .overlay(alignment: .topTrailing) {
            if claimed {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundStyle(Theme.green)
                    .padding(6)
            }
        }
    }
}

// MARK: - Savings strip

private struct SavingsStrip: View {
    var body: some View {
        HStack(spacing: 12) {
            item(icon: .discount, title: "Precios bajos", subtitle: "Ahorra en alimento ›")
            Divider().frame(height: 34)
            item(icon: .bag, title: "Envío gratis", subtitle: "Desde RD$1,500")
        }
        .padding(12)
        .background(Theme.greenLight.opacity(0.7), in: RoundedRectangle(cornerRadius: 14))
        .padding(.horizontal)
    }

    private func item(icon: Iconly, title: LocalizedStringKey, subtitle: LocalizedStringKey) -> some View {
        HStack(spacing: 10) {
            IconlyImage(icon, style: .bold, size: 26)
                .foregroundStyle(Theme.green)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.subheadline.weight(.semibold))
                Text(subtitle).font(.caption).foregroundStyle(.secondary)
            }
            .lineLimit(1)
            .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

// MARK: - Quick actions

private struct QuickActionsRow: View {
    private struct Action: Identifiable {
        let title: LocalizedStringKey
        let icon: Iconly
        let color: Color
        var badge: String?
        var id: Iconly { icon }
    }

    private let actions = [
        Action(title: "Puntos", icon: .star, color: .orange, badge: "+10"),
        Action(title: "Vacunas", icon: .shieldDone, color: .blue),
        Action(title: "Farmacia", icon: .activity, color: .red),
        Action(title: "Consulta", icon: .chat, color: .purple),
        Action(title: "Adopta", icon: .heart, color: .pink),
    ]

    var body: some View {
        HStack(alignment: .top) {
            ForEach(actions) { action in
                VStack(spacing: 6) {
                    IconlyImage(action.icon, style: .bold, size: 26)
                        .foregroundStyle(.white)
                        .frame(width: 52, height: 52)
                        .background(action.color.gradient, in: RoundedRectangle(cornerRadius: 14))
                        .overlay(alignment: .topTrailing) {
                            if let badge = action.badge {
                                Text(badge)
                                    .font(.caption2.bold())
                                    .foregroundStyle(.white)
                                    .padding(.horizontal, 5)
                                    .padding(.vertical, 2)
                                    .background(Theme.green, in: Capsule())
                                    .offset(x: 8, y: -6)
                            }
                        }
                    Text(action.title)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity)
            }
        }
        .padding(.horizontal, 8)
    }
}

// MARK: - Products

private struct SectionHeader: View {
    let title: LocalizedStringKey
    var badge: LocalizedStringKey?

    var body: some View {
        HStack(spacing: 8) {
            Text(title).font(.title2.bold())
            if let badge {
                HStack(spacing: 4) {
                    IconlyImage(.bag, style: .bold, size: 14)
                    Text(badge)
                }
                .font(.caption.weight(.semibold))
                    .foregroundStyle(Theme.greenDark)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Theme.greenLight, in: Capsule())
            }
            Spacer()
            IconlyImage(.arrowRight, size: 22)
                .foregroundStyle(.secondary)
        }
        .padding(.horizontal)
    }
}

private struct ProductCarousel: View {
    let title: LocalizedStringKey
    var badge: LocalizedStringKey?
    let products: [Product]

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(title: title, badge: badge)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(alignment: .top, spacing: 12) {
                    ForEach(products) { ProductCard(product: $0).frame(width: 150) }
                }
            }
            .contentMargins(.horizontal, 16, for: .scrollContent)
        }
    }
}

private struct ProductGrid: View {
    let title: LocalizedStringKey
    let products: [Product]

    private let columns = [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)]

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(title: title)
            LazyVGrid(columns: columns, spacing: 16) {
                ForEach(products) { ProductCard(product: $0) }
            }
            .padding(.horizontal)
        }
    }
}

private struct ProductCard: View {
    @Environment(CartStore.self) private var cart
    let product: Product
    @State private var addedCount = 0

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            RoundedRectangle(cornerRadius: 12)
                .fill(product.tint.opacity(0.15))
                .aspectRatio(1, contentMode: .fit)
                .overlay {
                    Image(systemName: product.symbol)
                        .font(.system(size: 48))
                        .foregroundStyle(product.tint)
                }
                .overlay(alignment: .topLeading) {
                    if let discount = product.discountPercent {
                        Text(verbatim: "-\(discount)%")
                            .font(.caption.bold())
                            .foregroundStyle(Theme.greenDark)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 3)
                            .background(Theme.highlight, in: Capsule())
                            .padding(8)
                    }
                }

            Text(product.name)
                .font(.subheadline)
                .lineLimit(2, reservesSpace: true)

            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text(product.price.pesos)
                    .font(.headline.weight(.heavy))
                    .foregroundStyle(Theme.green)
                if let original = product.originalPrice {
                    Text(original.pesos)
                        .font(.caption)
                        .strikethrough()
                        .foregroundStyle(.secondary)
                }
            }

            HStack(spacing: 4) {
                IconlyImage(.star, style: .bold, size: 12).foregroundStyle(.orange)
                Text(product.rating.formatted(.number.precision(.fractionLength(1))))
                Text("· \(product.sold.formatted(.number.notation(.compactName))) vendidos")
                    .lineLimit(1)
                Spacer(minLength: 0)
                Button {
                    cart.add(product)
                    addedCount += 1
                } label: {
                    IconlyImage(.buy, style: .bold, size: 16)
                        .foregroundStyle(.white)
                        .padding(7)
                        .background(Theme.green, in: Circle())
                }
                .sensoryFeedback(.increase, trigger: addedCount)
            }
            .font(.caption)
            .foregroundStyle(.secondary)
        }
    }
}

// MARK: - Perk banner

private struct PerkBanner: View {
    let onDismiss: () -> Void

    var body: some View {
        HStack(spacing: 10) {
            IconlyImage(.ticketStar, style: .bold, size: 22)
                .foregroundStyle(Theme.greenDark)
                .frame(width: 34, height: 34)
                .background(Theme.highlight, in: RoundedRectangle(cornerRadius: 8))
            VStack(alignment: .leading, spacing: 1) {
                Text("RD$100 de regalo")
                    .font(.subheadline.bold())
                Text("En pedidos desde RD$500")
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.75))
            }
            .foregroundStyle(.white)
            .lineLimit(1)
            .minimumScaleFactor(0.8)
            Spacer(minLength: 0)
            Button("Usar", action: onDismiss)
                .font(.subheadline.bold())
                .foregroundStyle(Theme.greenDark)
                .padding(.horizontal, 14)
                .padding(.vertical, 6)
                .background(.white, in: Capsule())
            Button(action: onDismiss) {
                Image(systemName: "xmark")
                    .font(.footnote.bold())
                    .foregroundStyle(.white)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(Theme.greenDark.opacity(0.95), in: RoundedRectangle(cornerRadius: 14))
        .padding(.horizontal)
        .padding(.bottom, 6)
    }
}

#Preview {
    ShopHomeView()
        .environment(CartStore())
}
