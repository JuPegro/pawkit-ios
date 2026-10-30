import SwiftUI

struct RootView: View {
    @Environment(CartStore.self) private var cart
    @State private var selection: AppTab = .home
    @State private var visibility = TabBarVisibility()

    var body: some View {
        GeometryReader { proxy in
            // Con indicador de inicio la barra baja dentro de su zona, dejando aire sobre él;
            // sin indicador se separa un poco del borde.
            let drop: CGFloat = proxy.safeAreaInsets.bottom > 0 ? proxy.safeAreaInsets.bottom - 26 : -10
            let showsBar = visibility.showsBar(for: selection)

            // Todas las pestañas quedan vivas para conservar su estado al cambiar.
            ZStack(alignment: .bottom) {
                ForEach(AppTab.allCases, id: \.self) { tab in
                    let isSelected = tab == selection
                    content(for: tab)
                        .opacity(isSelected ? 1 : 0)
                        // El cambio de pestaña es instantáneo; solo la barra anima su indicador.
                        .animation(nil, value: selection)
                        .allowsHitTesting(isSelected)
                        // `allowsHitTesting` no frena a los campos de texto nativos: un campo
                        // invisible de otra pestaña se quedaba con el toque y el foco. La pestaña
                        // activa va arriba y las demás quedan desactivadas.
                        .disabled(!isSelected)
                        .zIndex(isSelected ? 1 : 0)
                        .accessibilityHidden(!isSelected)
                        .environment(\.isTabActive, isSelected)
                        .environment(\.tabID, tab)
                        // Sin barra (páginas interiores) no se reserva su espacio.
                        .environment(\.tabBarReservedSpace,
                                     visibility.showsBar(for: tab) ? PawkitTabBar.height - drop + 8 : 0)
                }
                .environment(\.tabBarVisibility, visibility)

                // Difumina lo que pasa por debajo de la barra, hasta el borde de la pantalla.
                // Ya es transparente a media barra para que el vidrio deje ver el contenido.
                EdgeFade(edge: .bottom, reach: 0.55)
                    .frame(height: proxy.safeAreaInsets.bottom + PawkitTabBar.height - drop + 8)
                    .offset(y: proxy.safeAreaInsets.bottom)
                    // Por encima de la pestaña activa (zIndex 1).
                    .zIndex(2)
                    .opacity(showsBar ? 1 : 0)

                // Solo en las pantallas principales: baja y se esconde en las páginas interiores.
                PawkitTabBar(selection: $selection, cartCount: cart.itemCount)
                    .offset(y: showsBar ? drop : drop + PawkitTabBar.height + proxy.safeAreaInsets.bottom + 20)
                    .opacity(showsBar ? 1 : 0)
                    .allowsHitTesting(showsBar)
                    .zIndex(3)
            }
        }
    }

    @ViewBuilder
    private func content(for tab: AppTab) -> some View {
        switch tab {
        case .home: HomeView()
        case .shop: ShopView()
        case .pets: PetsView()
        case .appointments: AppointmentsView()
        case .cart: CartView()
        }
    }
}

#Preview {
    RootView()
        .environment(PetStore.preview)
        .environment(CartStore())
        .environment(RecentlyViewedStore())
}
