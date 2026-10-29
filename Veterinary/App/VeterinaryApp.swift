import SwiftUI

@main
struct VeterinaryApp: App {
    @State private var petStore = PetStore()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(petStore)
        }
    }
}
