import SwiftUI

@main
struct PawkitApp: App {
    @State private var petStore = PetStore()
    @State private var cartStore = CartStore()
    @State private var showsSplash = true

    var body: some Scene {
        WindowGroup {
            ZStack {
                RootView()
                    .environment(petStore)
                    .environment(cartStore)

                if showsSplash {
                    SplashView { showsSplash = false }
                }
            }
        }
    }
}
