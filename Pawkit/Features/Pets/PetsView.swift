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
                VStack(spacing: 18) {
                    header
                    segmentPicker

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
            .background(Color(.systemGroupedBackground))
            .reservesTabBarSpace()
            .toolbar(.hidden, for: .navigationBar)
            .sheet(isPresented: $isAddingPet) {
                AddPetView()
            }
        }
    }

    private var header: some View {
        HStack(spacing: 10) {
            Text(verbatim: "JP")
                .font(.headline.weight(.bold))
                .foregroundStyle(.white)
                .frame(width: 48, height: 48)
                .background(LinearGradient(colors: [Theme.green, Theme.greenDark],
                                           startPoint: .topLeading, endPoint: .bottomTrailing),
                            in: Circle())

            HStack(spacing: 10) {
                IconlyImage(.search, size: 22)
                    .foregroundStyle(.secondary)
                TextField("Search", text: $searchText)
                    .submitLabel(.search)
            }
            .padding(.horizontal, 16)
            .frame(height: 48)
            .background(Color(.systemBackground), in: Capsule())
            .overlay(Capsule().stroke(Color.primary.opacity(0.06)))

            IconlyImage(.notification, style: .bold, size: 24)
                .frame(width: 48, height: 48)
                .background(Color(.systemBackground), in: Circle())
        }
        .padding(.top, 8)
    }

    private var segmentPicker: some View {
        HStack(spacing: 0) {
            ForEach(PetsSegment.allCases, id: \.self) { item in
                Button {
                    withAnimation(.snappy) { segment = item }
                } label: {
                    Text(item.title)
                        .font(.headline.weight(segment == item ? .semibold : .medium))
                        .foregroundStyle(segment == item ? .primary : .secondary)
                        .padding(.horizontal, 20)
                        .padding(.vertical, 12)
                        .background {
                            if segment == item {
                                Capsule()
                                    .fill(Color(.systemBackground))
                                    .shadow(color: .black.opacity(0.08), radius: 8, y: 2)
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
        }
    }
}

#Preview {
    PetsView()
        .environment(PetStore.preview)
        .environment(CartStore())
}
