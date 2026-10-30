import SwiftUI

/// Tienda: encabezado fijo con el logo, buscador y chips de categorías; debajo, el feed como el
/// de Mascotas: artículos medianos de dos en dos y colecciones grandes por categoría.
struct ShopView: View {
    @State private var searchText = ""
    @State private var category: ProductCategory?
    @State private var openedProduct: Product?
    @State private var scrolledPage: String?
    @State private var isSearchActive = false
    @FocusState private var isSearchFocused: Bool
    /// Solo búsquedas reales del usuario.
    @State private var recentSearches: [String] =
        UserDefaults.standard.stringArray(forKey: "pawkit_recent_searches") ?? []

    #if DEBUG
    @State private var showsAnatomy = ProcessInfo.processInfo.arguments.contains("--preview-anatomy")
    #else
    @State private var showsAnatomy = false
    #endif
    /// Ruta de navegación: el avatar empuja el Perfil y, desde él, sus páginas.
    @State private var path = NavigationPath()

    private var query: String { searchText.trimmingCharacters(in: .whitespaces) }

    /// Artículos según el chip y la búsqueda de arriba.
    private var products: [Product] {
        ShopCatalog.products.filter { product in
            (category.map { product.category == $0 } ?? true)
                && (query.isEmpty || product.name.localizedCaseInsensitiveContains(query))
        }
    }


    private func commitSearch(_ term: String) {
        let cleaned = term.trimmingCharacters(in: .whitespaces)
        guard !cleaned.isEmpty else { return }
        searchText = cleaned
        withAnimation(.snappy) {
            recentSearches.removeAll { $0.caseInsensitiveCompare(cleaned) == .orderedSame }
            recentSearches.insert(cleaned, at: 0)
            if recentSearches.count > 10 {
                recentSearches = Array(recentSearches.prefix(10))
            }
            UserDefaults.standard.set(recentSearches, forKey: "pawkit_recent_searches")
        }
    }

    private func deleteRecentSearch(_ term: String) {
        withAnimation(.snappy) {
            recentSearches.removeAll { $0 == term }
            UserDefaults.standard.set(recentSearches, forKey: "pawkit_recent_searches")
        }
    }

    var body: some View {
        NavigationStack(path: $path) {
            ZStack {
                mainContent

                if isSearchActive {
                    searchOverlay
                        .transition(.opacity)
                        .zIndex(10)
                }
            }
            .tabBarRoot(pushed: !path.isEmpty || openedProduct != nil)
            .navigationDestination(item: $openedProduct) { ProductDetailView(product: $0) }
            .navigationDestination(for: SettingsPage.self) { $0.destination }
            .fullScreenCover(isPresented: $showsAnatomy) {
                AnatomyView()
            }
        }
    }

    private static let headerFadeHeight: CGFloat = 14
    private static let cardSpacing: CGFloat = 28
    /// La tarjeta empieza justo donde termina el degradado del encabezado.
    private static var feedTopMargin: CGFloat { headerFadeHeight }
    private static let extraDepth: CGFloat = 4

    /// Degradado con curva ease-out, igual que el del feed de Mascotas.
    private static func easedFade(_ color: Color) -> LinearGradient {
        LinearGradient(stops: [
            .init(color: color, location: 0),
            .init(color: color.opacity(0.92), location: 0.2),
            .init(color: color.opacity(0.72), location: 0.4),
            .init(color: color.opacity(0.45), location: 0.6),
            .init(color: color.opacity(0.18), location: 0.8),
            .init(color: color.opacity(0), location: 1),
        ], startPoint: .top, endPoint: .bottom)
    }

    /// Como el feed de Mascotas: encabezado fijo arriba y un artículo por pantalla, con scroll
    /// que encaja de a una tarjeta.
    private var mainContent: some View {
        ScrollView {
            if products.isEmpty {
                ContentUnavailableView.search(text: query)
                    .padding(.top, 40)
            } else {
                // Medianas de dos en dos; sin filtro, cada tanto una colección grande por categoría.
                LazyVStack(spacing: Self.cardSpacing) {
                    ForEach(ShopPage.paginate(products, collections: category == nil && query.isEmpty)) { page in
                        Group {
                            switch page {
                            case .pair(let first, let second):
                                VStack(spacing: Self.cardSpacing) {
                                    ProductMediumCard(product: first) { openedProduct = first }
                                    ProductMediumCard(product: second) { openedProduct = second }
                                }
                            case .single(let product):
                                VStack(spacing: Self.cardSpacing) {
                                    ProductMediumCard(product: product) { openedProduct = product }
                                    Color.clear
                                }
                            case .collection(let group, let items):
                                ProductCollectionCard(category: group, products: items,
                                                      onOpen: { openedProduct = $0 },
                                                      onShowAll: { withAnimation(.snappy) { category = group } })
                            }
                        }
                        .containerRelativeFrame(.vertical) { length, _ in length - Self.feedTopMargin }
                    }
                }
                .scrollTargetLayout()
                .padding(.horizontal, 16)
            }
        }
        .contentMargins(.top, Self.feedTopMargin, for: .scrollContent)
        .snapsToCards()
        .scrollIndicators(.hidden)
        .background { BrandBackdrop().ignoresSafeArea() }
        .safeAreaInset(edge: .top, spacing: 0) {
            VStack(spacing: 12) {
                header
                searchBar
                categoryChips
            }
            .padding(.bottom, 4)
            .background {
                // El mismo fondo (con el degradado verde) tapa las tarjetas que pasan por debajo
                // del encabezado y se desvanece en una franja corta al final.
                BrandBackdrop()
                    .mask {
                        VStack(spacing: 0) {
                            Color.black
                            Self.easedFade(.black)
                                .frame(height: Self.headerFadeHeight)
                        }
                    }
                    .padding(.bottom, -Self.headerFadeHeight)
                    .ignoresSafeArea(edges: .top)
            }
        }
        .reservesTabBarSpace(adjust: -Self.extraDepth)
        .toolbar(.hidden, for: .navigationBar)
        .scrollPosition(id: $scrolledPage)
        // Al cambiar el filtro, volver a la primera pantalla.
        .onChange(of: category) { scrolledPage = nil }
    }

    // MARK: - Encabezado

    private var header: some View {
        HStack {
            // Avatar del usuario (como en Mascotas): abre el Perfil. Con Body Analysis activo es
            // un menú con las dos opciones.
            if showsBodyAnalysis {
                Menu {
                    Button("Profile", systemImage: "person") { path.append(SettingsPage.profile) }
                    Button {
                        showsAnatomy = true
                    } label: {
                        Label("Body Analysis", systemImage: "dog")
                    }
                } label: {
                    UserAvatar(size: 38)
                }
            } else {
                Button { path.append(SettingsPage.profile) } label: { UserAvatar(size: 38) }
                    .buttonStyle(.plain)
            }
            Spacer()
            PawkitLogo(size: 30, dotColor: .white, showsMark: false,
                       outline: AnyShapeStyle(LinearGradient(colors: [Theme.green, Theme.greenDark],
                                                             startPoint: .top, endPoint: .bottom)))
            Spacer()
            ZStack(alignment: .topTrailing) {
                circleButton(icon: .notification, label: "Notifications")
                Circle()
                    .fill(Theme.green)
                    .frame(width: 8, height: 8)
                    .overlay(Circle().stroke(.white, lineWidth: 1.5))
                    .offset(x: -2, y: 2)
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, 4)
    }

    /// Body Analysis está oculto por ahora; se activa desde Perfil › Modo desarrollo (solo Debug)
    /// o se abre directo con `--preview-anatomy`.
    @AppStorage("devBodyAnalysis", store: .standard) private var showsBodyAnalysis = false

    private func circleButton(systemImage: String? = nil, icon: Iconly? = nil,
                              label: LocalizedStringKey) -> some View {
        Button {} label: {
            Group {
                if let icon {
                    IconlyImage(icon, style: .bold, size: 20)
                } else if let systemImage {
                    Image(systemName: systemImage).font(.system(size: 17, weight: .semibold))
                }
            }
            .foregroundStyle(.primary)
            .frame(width: 38, height: 38)
            .background(Color(.systemBackground))
            .cardStyle(in: Circle(), border: .white, borderWidth: 1.5)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(label))
    }

    // MARK: - Buscador

    private var searchBar: some View {
        // Botón (no un gesto de toque) para que el scroll no se quede con el toque.
        Button {
            // El foco lo pide el campo de la búsqueda cuando ya está en pantalla.
            withAnimation(.snappy) { isSearchActive = true }
        } label: {
            HStack(spacing: 10) {
                IconlyImage(.search, size: 18)
                    .foregroundStyle(.secondary)
                Group {
                    if searchText.isEmpty {
                        Text("Search products")
                    } else {
                        Text(verbatim: searchText)
                    }
                }
                    .font(.subheadline)
                    .foregroundStyle(searchText.isEmpty ? .secondary : .primary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Image(systemName: "qrcode.viewfinder")
                    .font(.system(size: 18))
                    .foregroundStyle(.secondary)
                    .accessibilityLabel(Text("Scan"))
            }
            .padding(.horizontal, 16)
            .frame(height: 52)
            .background(Color(.systemBackground))
            .cardStyle(in: Capsule(), border: .white, borderWidth: 1.5)
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .padding(.horizontal, 16)
    }

    // MARK: - Pantalla de Búsqueda (Overlay)

    private var searchOverlay: some View {
        VStack(spacing: 0) {
            // Header: Barra de búsqueda y botón redondo X
            HStack(spacing: 10) {
                HStack(spacing: 10) {
                    IconlyImage(.search, size: 18)
                        .foregroundStyle(.secondary)
                    TextField("Search", text: $searchText)
                        .font(.subheadline)
                        .focused($isSearchFocused)
                        .submitLabel(.search)
                        .autocorrectionDisabled()
                        .onSubmit {
                            commitSearch(searchText)
                        }
                    if !searchText.isEmpty {
                        Button {
                            searchText = ""
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .font(.system(size: 16))
                                .foregroundStyle(Color(.secondaryLabel))
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 14)
                .frame(height: 42)
                .background(Color(.secondarySystemBackground))
                .cardStyle(in: Capsule(), border: Color(.separator).opacity(0.15), borderWidth: 1)
                // Toda la cápsula enfoca el campo, no solo el texto.
                .contentShape(Capsule())
                .onTapGesture { isSearchFocused = true }

                Button {
                    withAnimation(.snappy) {
                        isSearchActive = false
                        isSearchFocused = false
                        searchText = ""
                    }
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(.primary)
                        .frame(width: 38, height: 38)
                        .background(Color(.systemBackground))
                        .cardStyle(in: Circle(), border: .white, borderWidth: 1.5)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Text("Close search"))
            }
            .padding(.horizontal, 16)
            .padding(.top, 4)
            .padding(.bottom, 12)

            // Contenido
            ScrollView {
                if query.isEmpty {
                    recentSearchesSection
                } else {
                    searchResultsSection
                }
            }
            .scrollDismissesKeyboard(.interactively)
        }
        .background(Color(.systemBackground))
        .reservesTabBarSpace()
        .toolbar(.hidden, for: .navigationBar)
        // Pedir el foco cuando la transición de entrada terminó; si iOS lo rechaza (la vista aún
        // no estaba lista), se reintenta unas veces.
        .task {
            for _ in 0..<5 {
                try? await Task.sleep(for: .milliseconds(150))
                isSearchFocused = true
                try? await Task.sleep(for: .milliseconds(50))
                if isSearchFocused { break }
            }
        }
    }

    private var recentSearchesSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            if !recentSearches.isEmpty {
                HStack {
                    Text("Recent searches")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.secondary)
                    Spacer()
                    Button("Clear all") {
                        withAnimation(.snappy) {
                            recentSearches.removeAll()
                            UserDefaults.standard.removeObject(forKey: "pawkit_recent_searches")
                        }
                    }
                    .font(.footnote.weight(.medium))
                    .foregroundStyle(.secondary)
                }
                .padding(.horizontal, 20)
                .padding(.top, 8)

                VStack(spacing: 6) {
                    ForEach(recentSearches, id: \.self) { term in
                        HStack(spacing: 14) {
                            IconlyImage(.search, size: 16)
                                .foregroundStyle(.secondary)
                                .frame(width: 38, height: 38)
                                .background(Color(.secondarySystemFill), in: RoundedRectangle(cornerRadius: 12, style: .continuous))

                            Text(term)
                                .font(.subheadline.weight(.medium))
                                .foregroundStyle(.primary)

                            Spacer()

                            Button {
                                deleteRecentSearch(term)
                            } label: {
                                Image(systemName: "xmark.circle.fill")
                                    .font(.system(size: 18))
                                    .foregroundStyle(Color(.tertiaryLabel))
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel(Text("Remove \(term)"))
                        }
                        .padding(.horizontal, 20)
                        .padding(.vertical, 6)
                        .contentShape(Rectangle())
                        .onTapGesture {
                            commitSearch(term)
                        }
                    }
                }
            } else {
                VStack(spacing: 12) {
                    IconlyImage(.search, size: 36)
                        .foregroundStyle(.tertiary)
                    Text("No recent searches")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity)
                .padding(.top, 40)
            }
        }
    }

    private var searchResultsSection: some View {
        VStack(alignment: .leading, spacing: 20) {
            if !products.isEmpty {
                VStack(alignment: .leading, spacing: 12) {
                    Text("Products")
                        .font(.title3.weight(.semibold))
                        .padding(.horizontal, 16)

                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 14) {
                        ForEach(products) { product in
                            ProductCard(product: product) { openedProduct = product }
                        }
                    }
                    .padding(.horizontal, 16)
                }
            }

            if products.isEmpty {
                ContentUnavailableView.search(text: query)
                    .padding(.top, 40)
            }
        }
        .padding(.vertical, 12)
    }

    // MARK: - Chips

    private var categoryChips: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(ProductCategory.allCases) { item in
                    let isSelected = item == category
                    HStack(spacing: 8) {
                        IconlyImage(item.icon, style: .bold, size: 13)
                            .foregroundStyle(isSelected ? Theme.green : .primary)
                            .frame(width: 26, height: 26)
                            .background(isSelected ? Color.white : Color(.secondarySystemFill), in: Circle())
                        Text(item.title)
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(isSelected ? .white : .primary)
                    }
                    .padding(.leading, 5)
                    .padding(.trailing, 12)
                    .frame(height: 36)
                    .background(isSelected ? Theme.green : Color(.systemBackground))
                    .cardStyle(in: Capsule(), border: isSelected ? Theme.green : .white, borderWidth: 1.5)
                    .contentShape(Capsule())
                    .onTapGesture {
                        withAnimation(.snappy) { category = isSelected ? nil : item }
                    }
                    .accessibilityElement(children: .combine)
                    .accessibilityLabel(Text(item.title))
                    .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : [.isButton])
                }
            }
            .padding(.vertical, 4)
        }
        .contentMargins(.horizontal, 16, for: .scrollContent)
        .sensoryFeedback(.selection, trigger: category)
    }

}

/// Fondo gris con los círculos verdes desenfocados arriba, anclado al borde de la pantalla. Se
/// usa detrás del feed y del encabezado fijo (Tienda y Mascotas) para que ambos coincidan.
struct BrandBackdrop: View {
    var body: some View {
        Color(.systemGroupedBackground)
            .overlay(alignment: .top) {
                HomeBackground()
                    .frame(height: 900)
                    .padding(.top, -260)
            }
            .allowsHitTesting(false)
    }
}

/// Círculos verdes grandes y desenfocados (como el fondo del login) que se funden hacia abajo
/// con el fondo de la pantalla. También se usa en Perfil.
struct HomeBackground: View {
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

#Preview {
    ShopView()
}
