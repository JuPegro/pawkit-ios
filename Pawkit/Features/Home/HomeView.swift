import SwiftUI

/// Inicio: encabezado con el logo, buscador, chips de servicios, una promoción y los servicios
/// recomendados cerca.
struct HomeView: View {
    @State private var searchText = ""
    @State private var category: ServiceCategory?
    @State private var openedProduct: Product?

    private var query: String { searchText.trimmingCharacters(in: .whitespaces) }

    private var services: [HomeService] {
        HomeCatalog.services.filter { service in
            (category.map { service.category == $0 } ?? true)
                && (query.isEmpty || String(localized: service.name).localizedCaseInsensitiveContains(query)
                    || service.provider.localizedCaseInsensitiveContains(query))
        }
    }

    /// Productos según el chip y la búsqueda de arriba; un chip de servicio sin productos no muestra ninguno.
    private var products: [Product] {
        if let category, category.productCategory == nil { return [] }
        return ShopCatalog.products.filter { product in
            (category?.productCategory.map { product.category == $0 } ?? true)
                && (query.isEmpty || product.name.localizedCaseInsensitiveContains(query))
        }
    }

    private var isFiltering: Bool { category != nil || !query.isEmpty }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 22) {
                    header
                    searchBar
                    categoryChips
                    if !isFiltering { PromoCard() }
                    if !services.isEmpty { recommended }
                    if !products.isEmpty {
                        HomeShopSection(products: products, showsBestSellers: !isFiltering) { openedProduct = $0 }
                    }
                    if services.isEmpty && products.isEmpty {
                        ContentUnavailableView.search(text: query)
                    }
                }
                .padding(.bottom, 16)
                // Fondo de círculos verdes desenfocados que se va con el scroll.
                .background(alignment: .top) {
                    HomeBackground()
                        .frame(height: 900)
                        .padding(.top, -260)
                        .allowsHitTesting(false)
                }
            }
            .background(Color(.systemGroupedBackground))
            .reservesTabBarSpace()
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(item: $openedProduct) { ProductDetailView(product: $0) }
        }
    }

    // MARK: - Encabezado

    private var header: some View {
        HStack {
            circleButton(systemImage: "line.3.horizontal", label: "Menu")
            Spacer()
            PawkitLogo(size: 30, dotColor: .white, showsMark: false,
                       outline: AnyShapeStyle(LinearGradient(colors: [Theme.green, Theme.greenDark],
                                                             startPoint: .top, endPoint: .bottom)))
            Spacer()
            ZStack(alignment: .topTrailing) {
                circleButton(icon: .notification, label: "Notifications")
                Circle()
                    .fill(Theme.green)
                    .frame(width: 10, height: 10)
                    .overlay(Circle().stroke(.white, lineWidth: 2))
                    .offset(x: -12, y: 12)
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, 4)
    }

    private func circleButton(systemImage: String? = nil, icon: Iconly? = nil,
                              label: LocalizedStringKey) -> some View {
        Button {} label: {
            Group {
                if let icon {
                    IconlyImage(icon, style: .bold, size: 22)
                } else if let systemImage {
                    Image(systemName: systemImage).font(.title3.weight(.semibold))
                }
            }
            .foregroundStyle(.primary)
            .frame(width: 52, height: 52)
            .background(Color(.systemBackground))
            .cardStyle(in: Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(label))
    }

    // MARK: - Buscador

    private var searchBar: some View {
        HStack(spacing: 12) {
            IconlyImage(.search, style: .bold, size: 18)
                .foregroundStyle(.primary)
                .frame(width: 40, height: 40)
                .background(Color(.secondarySystemFill), in: Circle())
            TextField("Search services and products", text: $searchText)
                .submitLabel(.search)
            Image(systemName: "qrcode.viewfinder")
                .font(.title3)
                .foregroundStyle(.secondary)
                .accessibilityLabel(Text("Scan"))
        }
        .padding(.leading, 6)
        .padding(.trailing, 16)
        .frame(height: 52)
        .background(Color(.systemBackground))
        .cardStyle(in: Capsule())
        .padding(.horizontal, 16)
    }

    // MARK: - Chips

    private var categoryChips: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 10) {
                ForEach(ServiceCategory.allCases) { item in
                    let isSelected = item == category
                    Button {
                        withAnimation(.snappy) { category = isSelected ? nil : item }
                    } label: {
                        HStack(spacing: 10) {
                            IconlyImage(item.icon, style: .bold, size: 18)
                                .foregroundStyle(isSelected ? Theme.green : .primary)
                                .frame(width: 38, height: 38)
                                .background(isSelected ? Color.white : Color(.secondarySystemFill), in: Circle())
                            Text(item.title)
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(isSelected ? .white : .primary)
                        }
                        .padding(.leading, 5)
                        .padding(.trailing, 16)
                        .frame(height: 48)
                        .background(isSelected ? Theme.green : Color(.systemBackground))
                        .cardStyle(in: Capsule())
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(isSelected ? .isSelected : [])
                }
            }
            .padding(.vertical, 4)
        }
        .contentMargins(.horizontal, 16, for: .scrollContent)
        .sensoryFeedback(.selection, trigger: category)
    }

    // MARK: - Recomendados

    private var recommended: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Recommended for you")
                    .font(.title3.weight(.semibold))
                Spacer()
                Button("View all") { withAnimation(.snappy) { category = nil } }
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            ForEach(services) { ServiceRow(service: $0) }
        }
        .padding(.horizontal, 16)
    }
}

/// Círculos verdes grandes y desenfocados (como el fondo del login) que se funden hacia abajo
/// con el fondo de la pantalla.
private struct HomeBackground: View {
    private struct Blob {
        let color: Color
        let size: CGFloat
        let x: CGFloat
        let y: CGFloat
    }

    private static let blobs: [Blob] = [
        Blob(color: Color(red: 0.62, green: 0.86, blue: 0.80), size: 480, x: -0.1, y: 0.28),
        Blob(color: Color(red: 0.86, green: 0.95, blue: 0.68), size: 420, x: 0.6, y: 0.2),
        Blob(color: Color(red: 0.55, green: 0.82, blue: 0.62), size: 460, x: 1.1, y: 0.42),
        Blob(color: Color(red: 0.72, green: 0.90, blue: 0.86), size: 400, x: 0.3, y: 0.55),
    ]

    var body: some View {
        GeometryReader { proxy in
            ZStack {
                ForEach(Self.blobs.indices, id: \.self) { index in
                    let blob = Self.blobs[index]
                    Circle()
                        .fill(blob.color)
                        .frame(width: blob.size, height: blob.size)
                        .position(x: proxy.size.width * blob.x, y: proxy.size.height * blob.y)
                }
            }
            .blur(radius: 90)
            .opacity(0.85)
            // Desvanecido largo y gradual: no se nota dónde termina.
            .mask(LinearGradient(stops: [
                .init(color: .black, location: 0),
                .init(color: .black, location: 0.35),
                .init(color: .black.opacity(0.6), location: 0.6),
                .init(color: .black.opacity(0.2), location: 0.82),
                .init(color: .clear, location: 1),
            ], startPoint: .top, endPoint: .bottom))
        }
    }
}

/// Promoción con foto: titular, subtítulo y botón para reservar.
private struct PromoCard: View {
    var body: some View {
        Color.clear
            .frame(height: 220)
            .overlay {
                Image("milo-treat").resizable().scaledToFill()
            }
            .overlay {
                LinearGradient(colors: [.black.opacity(0.1), .black.opacity(0.65)],
                               startPoint: .top, endPoint: .bottom)
            }
            .overlay(alignment: .topLeading) {
                IconlyImage(.paw, style: .bold, size: 34)
                    .foregroundStyle(.white)
                    .padding(18)
            }
            .overlay(alignment: .topTrailing) {
                Text("New")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(Theme.green, in: Capsule())
                    .padding(16)
            }
            .overlay(alignment: .bottomLeading) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Get 20% off")
                        .font(.system(size: 28, weight: .heavy, design: .rounded))
                    Text("On your first vet visit")
                        .font(.subheadline)
                        .opacity(0.9)
                    Button {} label: {
                        Text("Book now")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.black)
                            .padding(.horizontal, 20)
                            .frame(height: 40)
                            .background(.white, in: Capsule())
                    }
                    .buttonStyle(.plain)
                    .padding(.top, 8)
                }
                .foregroundStyle(.white)
                .padding(18)
            }
            .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
            .cardStyle(cornerRadius: 28)
            .padding(.horizontal, 16)
    }
}

/// Fila de servicio recomendado: foto, nombre, quién lo da, calificación, distancia y precio.
private struct ServiceRow: View {
    let service: HomeService

    var body: some View {
        HStack(spacing: 14) {
            Color.clear
                .frame(width: 92, height: 92)
                .overlay { Image(service.photo).resizable().scaledToFill() }
                .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))

            VStack(alignment: .leading, spacing: 4) {
                Text(service.name)
                    .font(.headline)
                    .lineLimit(1)
                Text("by \(service.provider)")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                Spacer(minLength: 4)
                HStack(spacing: 4) {
                    IconlyImage(.star, style: .bold, size: 14)
                        .foregroundStyle(.orange)
                    Text(service.rating.formatted(.number.precision(.fractionLength(1))))
                        .font(.caption.weight(.semibold))
                    Text(verbatim: "(\(service.reviews)) · \(service.distanceKm.formatted(.number.precision(.fractionLength(1)))) km")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Spacer(minLength: 6)
                    Text(verbatim: service.price.dollars)
                        .font(.headline)
                        .foregroundStyle(Theme.greenDark)
                }
            }
            .padding(.vertical, 4)
        }
        .padding(10)
        .frame(height: 112)
        .background(Color(.systemBackground))
        .cardStyle(cornerRadius: 24)
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    HomeView()
}
