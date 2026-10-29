import SwiftUI

@main
struct PawkitApp: App {
    @State private var petStore = PetStore()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(petStore)
        }
    }
}
