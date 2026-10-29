import SwiftUI

struct ProfileView: View {
    var body: some View {
        NavigationStack {
            ContentUnavailableView(
                "Profile",
                systemImage: "person.crop.circle",
                description: Text("Sign in to manage your account.")
            )
            .reservesTabBarSpace()
            .navigationTitle("Profile")
        }
    }
}

#Preview {
    ProfileView()
}
