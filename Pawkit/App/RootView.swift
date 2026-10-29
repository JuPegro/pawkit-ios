import SwiftUI

struct RootView: View {
    @Environment(CartStore.self) private var cart
    @State private var selection: AppTab = .home

    var body: some View {
        // Todas las pestañas quedan vivas para conservar su estado al cambiar.
        ZStack(alignment: .bottom) {
            ForEach(AppTab.allCases, id: \.self) { tab in
                let isSelected = tab == selection
                content(for: tab)
                    .opacity(isSelected ? 1 : 0)
                    .allowsHitTesting(isSelected)
                    .accessibilityHidden(!isSelected)
            }

            PawkitTabBar(selection: $selection, cartCount: cart.itemCount)
        }
    }

    @ViewBuilder
    private func content(for tab: AppTab) -> some View {
        switch tab {
        case .home: ShopHomeView()
        case .pets: PetListView()
        case .appointments: AppointmentsView()
        case .profile: ProfileView()
        case .cart: CartView()
        }
    }
}

#Preview {
    RootView()
        .environment(PetStore.preview)
        .environment(CartStore())
}
