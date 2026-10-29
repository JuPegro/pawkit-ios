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

    var symbol: String {
        switch self {
        case .home: "house.fill"
        case .pets: "pawprint.fill"
        case .appointments: "calendar"
        case .profile: "person.fill"
        case .cart: "cart.fill"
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
        HStack(spacing: 14) {
            HStack(spacing: 4) {
                ForEach(AppTab.barTabs, id: \.self) { tab in
                    Button {
                        withAnimation(.snappy) { selection = tab }
                    } label: {
                        Image(systemName: tab.symbol)
                            .font(.system(size: 20, weight: .semibold))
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

            Button {
                withAnimation(.snappy) { selection = .cart }
            } label: {
                Image(systemName: AppTab.cart.symbol)
                    .font(.system(size: 22, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(width: 64, height: 64)
                    .overlay(alignment: .topTrailing) {
                        if cartCount > 0 {
                            Text("\(cartCount)")
                                .font(.caption2.bold())
                                .foregroundStyle(Theme.green)
                                .frame(minWidth: 18, minHeight: 18)
                                .background(.white, in: Capsule())
                                .offset(x: -8, y: 8)
                        }
                    }
                    .contentShape(Circle())
            }
            .buttonStyle(.plain)
            .glassBackground(in: Circle(), tint: Theme.green)
            .accessibilityLabel("Carrito, \(cartCount) productos")
        }
        .sensoryFeedback(.selection, trigger: selection)
        .padding(.bottom, 4)
    }
}

#Preview {
    ZStack(alignment: .bottom) {
        LinearGradient(colors: [Theme.green, .white], startPoint: .top, endPoint: .bottom)
            .ignoresSafeArea()
        PawkitTabBar(selection: .constant(.home), cartCount: 2)
    }
}
