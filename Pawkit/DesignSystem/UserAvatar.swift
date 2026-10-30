import SwiftUI

/// Avatar del usuario: iniciales de su nombre sobre el degradado verde.
struct UserAvatar: View {
    var size: CGFloat = 36

    @AppStorage(UserProfile.nameKey) private var name = ""
    @AppStorage(UserProfile.emailKey) private var email = ""

    var body: some View {
        Text(verbatim: UserProfile.avatarInitials(name: name, email: email))
            .font(.system(size: size * 0.36, weight: .bold))
            .foregroundStyle(.white)
            .frame(width: size, height: size)
            .background(LinearGradient(colors: [Theme.green, Theme.greenDark], startPoint: .topLeading, endPoint: .bottomTrailing))
            .cardStyle(in: Circle(), border: .white, borderWidth: 2)
            .accessibilityLabel(Text("Profile"))
    }
}
