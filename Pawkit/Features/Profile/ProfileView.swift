import SwiftUI

struct ProfileView: View {
    @AppStorage("signInProvider") private var signInProvider = ""

    var body: some View {
        NavigationStack {
            ContentUnavailableView {
                Label("Profile", systemImage: "person.crop.circle")
            } description: {
                Text("Your profile is coming soon.")
            } actions: {
                Button("Sign out", role: .destructive) {
                    withAnimation(.easeInOut(duration: 0.35)) { signInProvider = "" }
                }
            }
            .reservesTabBarSpace()
            .navigationTitle("Profile")
        }
    }
}

#Preview {
    ProfileView()
}
