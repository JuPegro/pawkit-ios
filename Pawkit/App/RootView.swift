import SwiftUI

struct RootView: View {
    @Environment(CartStore.self) private var cart

    var body: some View {
        TabView {
            ShopHomeView()
                .tabItem { Label("Inicio", systemImage: "house.fill") }

            PetListView()
                .tabItem { Label("Mascotas", systemImage: "pawprint.fill") }

            AppointmentsView()
                .tabItem { Label("Citas", systemImage: "calendar") }

            CartView()
                .tabItem { Label("Carrito", systemImage: "cart.fill") }
                .badge(cart.itemCount)

            ProfileView()
                .tabItem { Label("Perfil", systemImage: "person.crop.circle") }
        }
    }
}

#Preview {
    RootView()
        .environment(PetStore.preview)
        .environment(CartStore())
}
