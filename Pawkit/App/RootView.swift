import SwiftUI

struct RootView: View {
    var body: some View {
        TabView {
            PetListView()
                .tabItem { Label("Mascotas", systemImage: "pawprint.fill") }

            AppointmentsView()
                .tabItem { Label("Citas", systemImage: "calendar") }

            ProfileView()
                .tabItem { Label("Perfil", systemImage: "person.crop.circle") }
        }
    }
}

#Preview {
    RootView()
        .environment(PetStore.preview)
}
