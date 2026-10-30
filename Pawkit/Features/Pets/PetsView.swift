import SwiftUI

enum PetsSegment: CaseIterable {
    case forYou, following, myPets

    var title: LocalizedStringResource {
        switch self {
        case .forYou: "For You"
        case .following: "Following"
        case .myPets: "My Pets"
        }
    }
}

/// Pestaña Mascotas: feed social de tiendas, veterinarios y dueños, más tus mascotas.
struct PetsView: View {
    @State private var segment: PetsSegment = .forYou
    @State private var searchText = ""
    /// Ruta de navegación: el avatar empuja el Perfil y, desde él, sus páginas.
    @State private var path = NavigationPath()
    @State private var openedPost: FeedPost.ID?
    @Namespace private var segmentIndicator

    private static let headerFadeHeight: CGFloat = 14
    /// Mayor que `headerFadeHeight`: la tarjeta que se va queda bajo la parte sólida del encabezado.
    private static let cardSpacing: CGFloat = 28
    /// La tarjeta empieza justo donde termina el degradado del encabezado, sin quedar debajo.
    private static var feedTopMargin: CGFloat { headerFadeHeight }
    /// El feed llega un poco más abajo que el espacio reservado para la barra: las tarjetas
    /// quedan a unos 20 pt de ella.
    private static let extraDepth: CGFloat = 4

    /// Degradado con curva ease-out: se desvanece sin dejar un borde marcado.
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

    var body: some View {
        NavigationStack(path: $path) {
            ScrollView {
                VStack(spacing: 14) {
                    switch segment {
                    case .forYou:
                        feed(FeedCatalog.items)
                    case .following:
                        feed(FeedCatalog.items.filter(\.isFollowed))
                    case .myPets:
                        MyPetsSection(topInset: Self.feedTopMargin, spacing: Self.cardSpacing) {
                            path.append(SettingsPage.addPet)
                        }
                            .padding(.bottom, 16)
                    }
                }
                // Sin margen inferior en el feed: el final del contenido coincide con la última
                // página, así el scroll no pasa de ella.
                .padding(.horizontal, 16)
            }
            // Margen como contentMargins (no padding) para que el snapping lo respete: la tarjeta
            // activa queda justo debajo del degradado.
            .contentMargins(.top, Self.feedTopMargin, for: .scrollContent)
            .snapsToCards()
            .scrollIndicators(.hidden)
            .background { BrandBackdrop().ignoresSafeArea() }
            // Encabezado fijo; el feed pasa por debajo difuminándose.
            .safeAreaInset(edge: .top, spacing: 0) {
                VStack(spacing: 10) {
                    header
                    segmentPicker
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 4)
                .background {
                    // El mismo fondo con el degradado verde tapa lo que ya pasó y se desvanece en
                    // una franja corta para que la siguiente tarjeta entre suave.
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
            .task {
                for slide in FeedCatalog.items.flatMap(\.slides) {
                    if let video = slide.video { LoopingVideoCache.shared.preload(video) }
                }
            }
            .tabBarRoot(pushed: !path.isEmpty || openedPost != nil)
            .navigationDestination(for: SettingsPage.self) { $0.destination }
            .navigationDestination(item: $openedPost) { id in
                if case .post(let post)? = FeedCatalog.items.first(where: { $0.id == id }),
                   let pet = post.pet, let profile = pet.profile {
                    PetDetailView(pet: pet, profile: profile,
                                  coverVideo: post.slides.compactMap(\.video).first,
                                  postVideos: post.slides.compactMap(\.video))
                }
            }
        }
    }

    /// Como en la Tienda: avatar, logo y notificaciones arriba; el buscador debajo.
    private var header: some View {
        VStack(spacing: 12) {
            HStack {
                Button { path.append(SettingsPage.profile) } label: { UserAvatar(size: 38) }
                    .buttonStyle(.plain)
                Spacer()
                PawkitLogo(size: 30, dotColor: .white, showsMark: false,
                           outline: AnyShapeStyle(LinearGradient(colors: [Theme.green, Theme.greenDark],
                                                                 startPoint: .top, endPoint: .bottom)))
                Spacer()
                IconlyImage(.notification, style: .bold, size: 20)
                    .frame(width: 38, height: 38)
                    .background(Color(.systemBackground))
                    .cardStyle(in: Circle(), border: .white, borderWidth: 1.5)
                    .accessibilityLabel(Text("Notifications"))
            }

            HStack(spacing: 8) {
                IconlyImage(.search, size: 18)
                    .foregroundStyle(.secondary)
                TextField("Search", text: $searchText)
                    .font(.subheadline)
                    .submitLabel(.search)
            }
            .padding(.horizontal, 16)
            .frame(height: 44)
            .background(Color(.systemBackground))
            .cardStyle(in: Capsule(), border: .white, borderWidth: 1.5)
        }
        .padding(.top, 4)
    }

    private var segmentPicker: some View {
        HStack(spacing: 0) {
            ForEach(PetsSegment.allCases, id: \.self) { item in
                Button {
                    withAnimation(.snappy) { segment = item }
                } label: {
                    Text(item.title)
                        .font(.subheadline.weight(segment == item ? .semibold : .medium))
                        .foregroundStyle(segment == item ? .primary : .secondary)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 8)
                        .background {
                            if segment == item {
                                Capsule()
                                    .fill(Color(.systemBackground))
                                    .cardStyle(in: Capsule())
                                    .matchedGeometryEffect(id: "segment", in: segmentIndicator)
                            }
                        }
                }
                .buttonStyle(.plain)
                .frame(maxWidth: .infinity)
                .accessibilityAddTraits(segment == item ? .isSelected : [])
            }
        }
        .sensoryFeedback(.selection, trigger: segment)
    }

    @ViewBuilder
    private func mediumCard(_ item: FeedItem) -> some View {
        switch item {
        case .post(let post): FeedMediumPostCard(post: post) { openedPost = post.id }
        case .shop(let shop): FeedShopCard(shop: shop)
        }
    }

    @ViewBuilder
    private func feed(_ items: [FeedItem]) -> some View {
        if items.isEmpty {
            ContentUnavailableView(
                "No posts yet",
                systemImage: "pawprint",
                description: Text("Posts from shops and vets you follow will show up here.")
            )
            .padding(.top, 40)
        } else {
            // Cada página ocupa el alto visible: una tarjeta grande o dos medianas.
            // El snapping va por página, así las dos medianas entran y salen juntas.
            LazyVStack(spacing: Self.cardSpacing) {
                ForEach(FeedPage.paginate(items)) { page in
                    Group {
                        switch page {
                        case .single(.post(let post)):
                            FeedPostCard(post: post) { openedPost = post.id }
                        case .single(.shop(let shop)):
                            FeedShopCard(shop: shop)
                        case .pair(let first, let second):
                            VStack(spacing: Self.cardSpacing) {
                                mediumCard(first)
                                mediumCard(second)
                            }
                        }
                    }
                    .containerRelativeFrame(.vertical) { length, _ in
                        length - Self.feedTopMargin
                    }
                }
            }
            .scrollTargetLayout()
        }
    }
}

extension View {
    /// Al soltar el scroll la tarjeta más cercana se acomoda arriba; en iOS 18+ avanza de a una.
    @ViewBuilder
    func snapsToCards() -> some View {
        if #available(iOS 18.0, *) {
            scrollTargetBehavior(.viewAligned(limitBehavior: .alwaysByOne))
        } else {
            scrollTargetBehavior(.viewAligned)
        }
    }
}

#Preview {
    PetsView()
        .environment(PetStore.preview)
        .environment(CartStore())
        .environment(RecentlyViewedStore())
}
