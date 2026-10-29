import SwiftUI

struct ProfileView: View {
    var body: some View {
        NavigationStack {
            ContentUnavailableView(
                "Perfil",
                systemImage: "person.crop.circle",
                description: Text("Inicia sesión para gestionar tu cuenta.")
            )
            .reservesTabBarSpace()
            .navigationTitle("Perfil")
        }
    }
}

#Preview {
    ProfileView()
}
