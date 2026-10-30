import SwiftUI

@main
struct PawkitApp: App {
    @State private var petStore = PetStore()
    @State private var cartStore = CartStore()
    @State private var recentlyViewed = RecentlyViewedStore()
    @State private var showsSplash = true
    /// Proveedor con el que se inició sesión; vacío si no hay sesión.
    @AppStorage("signInProvider") private var signInProvider = ""

    var body: some Scene {
        WindowGroup {
            ZStack {
                RootView()
                    .environment(petStore)
                    .environment(cartStore)
                    .environment(recentlyViewed)

                if signInProvider.isEmpty {
                    LoginView { provider in
                        withAnimation(.easeInOut(duration: 0.35)) { signInProvider = provider.rawValue }
                    }
                    .transition(.opacity)
                }

                if showsSplash {
                    SplashView { showsSplash = false }
                }
            }
            // Sin barras de scroll en toda la app (listas, scrolls y carruseles).
            .scrollIndicators(.hidden)
        }
    }
}
