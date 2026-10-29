import SwiftUI

enum AppTab: Hashable, CaseIterable {
    case home, pets, appointments, profile, cart

    static let barTabs: [AppTab] = [.home, .pets, .appointments, .profile]

    var title: String {
        switch self {
        case .home: "Inicio"
        case .pets: "Mascotas"
        case .appointments: "Citas"
        case .profile: "Perfil"
        case .cart: "Carrito"
        }
    }

    var icon: Iconly {
        switch self {
        case .home: .home
        case .pets: .paw
        case .appointments: .calendar
        case .profile: .user
        case .cart: .buy
        }
    }
}

extension View {
    /// Reserva el espacio de la barra flotante. Se aplica dentro del NavigationStack,
    /// sobre el ScrollView o List, porque el NavigationStack no propaga insets externos.
    func reservesTabBarSpace() -> some View {
        safeAreaInset(edge: .bottom, spacing: 0) {
            Color.clear.frame(height: PawkitTabBar.height)
        }
    }
}

struct PawkitTabBar: View {
    static let height: CGFloat = 72

    @Binding var selection: AppTab
    let cartCount: Int
    @Namespace private var indicator

    var body: some View {
        // La cápsula siempre queda centrada; el carrito entra a la derecha sin desplazarla.
        tabsCapsule
            .frame(maxWidth: .infinity)
            .overlay(alignment: .trailing) {
                if cartCount > 0 {
                    cartButton
                        .padding(.trailing, 14)
                        .transition(.scale(scale: 0.4).combined(with: .opacity))
                }
            }
            .animation(.spring(duration: 0.35, bounce: 0.3), value: cartCount > 0)
            .sensoryFeedback(.selection, trigger: selection)
            .padding(.bottom, 4)
    }

    private var tabsCapsule: some View {
        HStack(spacing: 4) {
            ForEach(AppTab.barTabs, id: \.self) { tab in
                Button {
                    withAnimation(.snappy) { selection = tab }
                } label: {
                    IconlyImage(tab.icon, style: selection == tab ? .bold : .light)
                        .foregroundStyle(selection == tab ? Theme.green : .primary)
                        .frame(width: 54, height: 54)
                        .background {
                            if selection == tab {
                                Circle()
                                    .fill(.white)
                                    .shadow(color: .black.opacity(0.12), radius: 6, y: 2)
                                    .matchedGeometryEffect(id: "indicator", in: indicator)
                            }
                        }
                        .contentShape(Circle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(tab.title)
                .accessibilityAddTraits(selection == tab ? .isSelected : [])
            }
        }
        .padding(5)
        .glassBackground(in: Capsule())
    }

    private var cartButton: some View {
        Button {
            withAnimation(.snappy) { selection = .cart }
        } label: {
            IconlyImage(AppTab.cart.icon, style: .bold, size: 24)
                .foregroundStyle(.white)
                .frame(width: 58, height: 58)
                .overlay(alignment: .topTrailing) {
                    Text("\(cartCount)")
                        .font(.caption2.bold())
                        .foregroundStyle(Theme.green)
                        .frame(minWidth: 18, minHeight: 18)
                        .background(.white, in: Capsule())
                        .offset(x: -6, y: 6)
                        .contentTransition(.numericText())
                }
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .glassBackground(in: Circle(), tint: Theme.green)
        .accessibilityLabel("Carrito, \(cartCount) productos")
    }
}

#Preview {
    ZStack(alignment: .bottom) {
        LinearGradient(colors: [Theme.green, .white], startPoint: .top, endPoint: .bottom)
            .ignoresSafeArea()
        PawkitTabBar(selection: .constant(.home), cartCount: 2)
    }
}
