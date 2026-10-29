import SwiftUI

struct RootView: View {
    @Environment(CartStore.self) private var cart
    @State private var selection: AppTab = .home

    var body: some View {
        GeometryReader { proxy in
            // Con indicador de inicio la barra baja dentro de su zona, dejando aire sobre él;
            // sin indicador se separa un poco del borde.
            let drop: CGFloat = proxy.safeAreaInsets.bottom > 0 ? proxy.safeAreaInsets.bottom - 26 : -10

            // Todas las pestañas quedan vivas para conservar su estado al cambiar.
            ZStack(alignment: .bottom) {
                ForEach(AppTab.allCases, id: \.self) { tab in
                    let isSelected = tab == selection
                    content(for: tab)
                        .opacity(isSelected ? 1 : 0)
                        // El cambio de pestaña es instantáneo; solo la barra anima su indicador.
                        .animation(nil, value: selection)
                        .allowsHitTesting(isSelected)
                        .accessibilityHidden(!isSelected)
                }
                .environment(\.tabBarReservedSpace, PawkitTabBar.height - drop + 8)

                PawkitTabBar(selection: $selection, cartCount: cart.itemCount)
                    .offset(y: drop)
            }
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
