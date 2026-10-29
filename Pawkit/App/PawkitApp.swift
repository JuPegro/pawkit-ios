import SwiftUI

@main
struct PawkitApp: App {
    @State private var petStore = PetStore()
    @State private var cartStore = CartStore()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(petStore)
                .environment(cartStore)
        }
    }
}
