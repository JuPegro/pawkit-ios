import SwiftUI

/// Avatar del usuario: su foto de perfil o, si no tiene, las iniciales sobre el degradado verde.
struct UserAvatar: View {
    var size: CGFloat = 36

    @AppStorage(UserProfile.nameKey) private var name = ""
    @AppStorage(UserProfile.emailKey) private var email = ""
    @AppStorage(UserProfile.photoKey) private var photo: Data?

    var body: some View {
        Group {
            if let photo, let image = UIImage(data: photo) {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
                    .allowsHitTesting(false)
            } else {
                Text(verbatim: UserProfile.avatarInitials(name: name, email: email))
                    .font(.system(size: size * 0.36, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(LinearGradient(colors: [Theme.green, Theme.greenDark],
                                               startPoint: .topLeading, endPoint: .bottomTrailing))
            }
        }
        .frame(width: size, height: size)
        .clipShape(Circle())
        .cardStyle(in: Circle(), border: .white, borderWidth: 2)
            .accessibilityLabel(Text("Profile"))
    }
}
