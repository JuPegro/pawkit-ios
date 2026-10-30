import SwiftUI

enum AppTab: Hashable, CaseIterable {
    case home, shop, pets, appointments, cart

    static let barTabs: [AppTab] = [.home, .shop, .pets, .appointments]

    var title: LocalizedStringResource {
        switch self {
        case .home: "Home"
        case .shop: "Shop"
        case .pets: "Pets"
        case .appointments: "Appointments"
        case .cart: "Cart"
        }
    }

    var icon: Iconly {
        switch self {
        case .home: .home
        case .shop: .bag
        case .pets: .paw
        case .appointments: .calendar
        case .cart: .buy
        }
    }
}

/// Si la pantalla principal de cada pestaña está a la vista. La barra solo se muestra en las
/// pantallas principales: al entrar a una página interior se esconde.
@Observable
final class TabBarVisibility {
    var rootsOnScreen: [AppTab: Bool] = [:]

    func showsBar(for tab: AppTab) -> Bool { rootsOnScreen[tab] ?? true }
}

extension EnvironmentValues {
    /// Alto que el contenido debe dejar libre abajo para no quedar tapado por la barra.
    @Entry var tabBarReservedSpace: CGFloat = PawkitTabBar.height
    @Entry var tabBarVisibility: TabBarVisibility?
    /// Pestaña a la que pertenece la vista.
    @Entry var tabID: AppTab?
    /// Si la pestaña que contiene la vista es la que está en pantalla.
    @Entry var isTabActive: Bool = true
}

extension View {
    /// Marca la pantalla principal de una pestaña: mientras está a la vista se muestra la barra;
    /// al empujar otra página encima (deja de estar a la vista) la barra se esconde.
    /// `pushed` (si la pestaña sabe que hay una página encima) esconde la barra al instante, sin
    /// esperar a que termine la animación de entrada.
    func tabBarRoot(pushed: Bool = false) -> some View {
        modifier(TabBarRoot(pushed: pushed))
    }

    /// Reserva el espacio de la barra flotante. Se aplica dentro del NavigationStack,
    /// sobre el ScrollView o List, porque el NavigationStack no propaga insets externos.
    /// `adjust` agranda (negativo) o achica el área visible respecto a la barra.
    func reservesTabBarSpace(adjust: CGFloat = 0) -> some View {
        modifier(TabBarSpace(adjust: adjust))
    }
}

private struct TabBarRoot: ViewModifier {
    var pushed: Bool

    @Environment(\.tabBarVisibility) private var visibility
    @Environment(\.tabID) private var tab

    func body(content: Content) -> some View {
        content
            .onAppear { set(!pushed) }
            .onDisappear { set(false) }
            .onChange(of: pushed) { set(!pushed) }
    }

    private func set(_ onScreen: Bool) {
        guard let tab else { return }
        withAnimation(.snappy) { visibility?.rootsOnScreen[tab] = onScreen }
    }
}

private struct TabBarSpace: ViewModifier {
    var adjust: CGFloat = 0
    @Environment(\.tabBarReservedSpace) private var space

    func body(content: Content) -> some View {
        content.safeAreaInset(edge: .bottom, spacing: 0) {
            Color.clear.frame(height: max(0, space + adjust))
        }
    }
}

struct PawkitTabBar: View {
    private static let itemSize: CGFloat = 44
    private static let itemSpacing: CGFloat = 4
    private static let capsulePadding: CGFloat = 4
    private static let cartGap: CGFloat = 10

    static let height = itemSize + capsulePadding * 2

    /// Desplazamiento del carrito desde el borde derecho de la cápsula hasta su lugar.
    private static let cartTravel = height + cartGap

    @Binding var selection: AppTab
    let cartCount: Int
    @Namespace private var indicator
    @Namespace private var glass
    /// Mientras el carrito entra o sale el vidrio se funde con la cápsula;
    /// en reposo el spacing queda por debajo de `cartGap` y son dos piezas separadas.
    @State private var glassMerges = false

    var body: some View {
        GlassGroup(spacing: glassMerges ? 24 : Self.cartGap - 4) {
            // La cápsula siempre queda centrada; el carrito brota de su borde derecho.
            tabsCapsule
                .overlay(alignment: .trailing) {
                    if cartCount > 0 {
                        cartButton
                            .offset(x: Self.cartTravel)
                            .transition(.emerge(fromX: -Self.cartTravel))
                    }
                }
        }
        .frame(maxWidth: .infinity)
        .frame(height: Self.height)
        .animation(.spring(duration: 0.3, bounce: 0.2), value: cartCount > 0)
        .onChange(of: cartCount > 0) {
            glassMerges = true
            Task {
                try? await Task.sleep(for: .seconds(0.2))
                withAnimation(.smooth(duration: 0.15)) { glassMerges = false }
            }
        }
        .sensoryFeedback(.selection, trigger: selection)
    }

    private var tabsCapsule: some View {
        HStack(spacing: Self.itemSpacing) {
            ForEach(AppTab.barTabs, id: \.self) { tab in
                Button {
                    withAnimation(.snappy) { selection = tab }
                } label: {
                    IconlyImage(tab.icon, style: .bold, size: 22)
                        .foregroundStyle(selection == tab ? Theme.green : .primary)
                        .frame(width: Self.itemSize, height: Self.itemSize)
                        .background {
                            if selection == tab {
                                // Burbuja de vidrio en su propio grupo, para que no se funda con
                                // el vidrio de la cápsula.
                                GlassGroup(spacing: 0) {
                                    Color.clear.glassBackground(in: Circle())
                                }
                                .matchedGeometryEffect(id: "indicator", in: indicator)
                            }
                        }
                        .contentShape(Circle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Text(tab.title))
                .accessibilityAddTraits(selection == tab ? .isSelected : [])
            }
        }
        .padding(Self.capsulePadding)
        .glassBackground(in: Capsule(), id: "tabs", namespace: glass)
    }

    private var cartButton: some View {
        Button {
            withAnimation(.snappy) { selection = .cart }
        } label: {
            IconlyImage(.cartSolid, style: .bold, size: 28)
                .foregroundStyle(.white)
                .overlay {
                    // Centrado sobre la canasta del ícono, no sobre el ícono completo.
                    Text(verbatim: cartCount > 99 ? "99+" : "\(cartCount)")
                        .font(.system(size: 10, weight: .heavy, design: .rounded))
                        .foregroundStyle(Theme.green)
                        .minimumScaleFactor(0.6)
                        .frame(width: 16)
                        .offset(x: 1.8, y: -0.9)
                        .contentTransition(.numericText())
                }
                .frame(width: Self.height, height: Self.height)
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .glassBackground(in: Circle(), tint: Theme.green, id: "cart", namespace: glass)
        .accessibilityLabel("Cart, \(cartCount) items")
    }
}

private struct EmergeModifier: ViewModifier {
    let offsetX: CGFloat
    let scale: CGFloat
    let opacity: Double

    func body(content: Content) -> some View {
        content
            .scaleEffect(scale)
            .offset(x: offsetX)
            .opacity(opacity)
    }
}

private extension AnyTransition {
    /// Aparece desde `fromX` (relativo a su posición final) creciendo hasta su lugar.
    static func emerge(fromX x: CGFloat) -> AnyTransition {
        .modifier(
            active: EmergeModifier(offsetX: x, scale: 0.5, opacity: 0),
            identity: EmergeModifier(offsetX: 0, scale: 1, opacity: 1)
        )
    }
}

#Preview {
    ZStack(alignment: .bottom) {
        LinearGradient(colors: [Theme.green, .white], startPoint: .top, endPoint: .bottom)
            .ignoresSafeArea()
        PawkitTabBar(selection: .constant(.home), cartCount: 2)
    }
}
