import SwiftUI

/// Avatar del usuario: iniciales de su nombre (o un ícono si aún no lo puso) sobre el degradado verde.
struct UserAvatar: View {
    var size: CGFloat = 36

    @AppStorage(UserProfile.nameKey) private var name = ""

    var body: some View {
        let initials = UserProfile.initials(from: name)
        Group {
            if initials.isEmpty {
                IconlyImage(.user, style: .bold, size: size * 0.46)
            } else {
                Text(verbatim: initials).font(.system(size: size * 0.36, weight: .bold))
            }
        }
        .foregroundStyle(.white)
        .frame(width: size, height: size)
        .background(LinearGradient(colors: [Theme.green, Theme.greenDark], startPoint: .topLeading, endPoint: .bottomTrailing))
        .cardStyle(in: Circle(), border: .white, borderWidth: 2)
        .accessibilityLabel(Text("Profile"))
    }
}
