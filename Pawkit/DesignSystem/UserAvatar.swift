import SwiftUI

/// Avatar del usuario: iniciales sobre el degradado verde, con borde blanco.
struct UserAvatar: View {
    var initials = "JP"
    var size: CGFloat = 36

    var body: some View {
        Text(verbatim: initials)
            .font(.system(size: size * 0.36, weight: .bold))
            .foregroundStyle(.white)
            .frame(width: size, height: size)
            .background(LinearGradient(colors: [Theme.green, Theme.greenDark],
                                       startPoint: .topLeading, endPoint: .bottomTrailing))
            .cardStyle(in: Circle(), border: .white, borderWidth: 2)
            .accessibilityLabel(Text("Profile"))
    }
}
