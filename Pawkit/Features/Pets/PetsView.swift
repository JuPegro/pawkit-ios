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
    @State private var isAddingPet = false
    @Namespace private var segmentIndicator

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    switch segment {
                    case .forYou:
                        feed(FeedCatalog.items)
                    case .following:
                        feed(FeedCatalog.items.filter(\.isFollowed))
                    case .myPets:
                        MyPetsSection { isAddingPet = true }
                    }
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 16)
            }
            // Margen como contentMargins (no padding) para que el snapping lo respete.
            .contentMargins(.top, 8, for: .scrollContent)
            .snapsToCards()
            .background(Color(.systemGroupedBackground))
            // Encabezado fijo; el feed pasa por debajo difuminándose.
            .safeAreaInset(edge: .top, spacing: 0) {
                VStack(spacing: 14) {
                    header
                    segmentPicker
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 6)
                .background {
                    // Sólido detrás del encabezado (no se ve lo que ya pasó) y una franja corta
                    // de degradado debajo para que la siguiente tarjeta entre suave.
                    VStack(spacing: 0) {
                        Color(.systemGroupedBackground)
                        LinearGradient(colors: [Color(.systemGroupedBackground),
                                                Color(.systemGroupedBackground).opacity(0)],
                                       startPoint: .top, endPoint: .bottom)
                            .frame(height: 12)
                    }
                    .padding(.bottom, -12)
                    .ignoresSafeArea(edges: .top)
                    .allowsHitTesting(false)
                }
            }
            .reservesTabBarSpace()
            .toolbar(.hidden, for: .navigationBar)
            .sheet(isPresented: $isAddingPet) {
                AddPetView()
            }
        }
    }

    private var header: some View {
        HStack(spacing: 8) {
            Text(verbatim: "JP")
                .font(.footnote.weight(.bold))
                .foregroundStyle(.white)
                .frame(width: 36, height: 36)
                .background(LinearGradient(colors: [Theme.green, Theme.greenDark],
                                           startPoint: .topLeading, endPoint: .bottomTrailing))
                .cardStyle(in: Circle(), border: .white, borderWidth: 2)

            HStack(spacing: 8) {
                IconlyImage(.search, size: 18)
                    .foregroundStyle(.secondary)
                TextField("Search", text: $searchText)
                    .font(.subheadline)
                    .submitLabel(.search)
            }
            .padding(.horizontal, 14)
            .frame(height: 38)
            .background(Color(.systemBackground))
            .cardStyle(in: Capsule(), border: .white, borderWidth: 1.5)

            IconlyImage(.notification, style: .bold, size: 20)
                .frame(width: 38, height: 38)
                .background(Color(.systemBackground))
                .cardStyle(in: Circle(), border: .white, borderWidth: 1.5)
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
    private func feed(_ items: [FeedItem]) -> some View {
        if items.isEmpty {
            ContentUnavailableView(
                "No posts yet",
                systemImage: "pawprint",
                description: Text("Posts from shops and vets you follow will show up here.")
            )
            .padding(.top, 40)
        } else {
            LazyVStack(spacing: 16) {
                ForEach(items) { item in
                    switch item {
                    case .post(let post): FeedPostCard(post: post)
                    case .shop(let shop): FeedShopCard(shop: shop)
                    }
                }
            }
            .scrollTargetLayout()
        }
    }
}

private extension View {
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
}
