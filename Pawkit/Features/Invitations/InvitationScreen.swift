import SwiftUI

/// Pantalla completa que aparece al entrar a la app cuando alguien te invitó como co-dueño:
/// foto grande, quién te invita y "deslizar para aceptar". Entra con animación y una campanita.
struct InvitationScreen: View {
    let invitation: Invitation
    /// "Ahora no": se oculta hasta la próxima vez que entres.
    var onSnooze: () -> Void

    @AppStorage(InviteServer.key, store: .standard) private var server = InviteServer()
    @AppStorage(CoOwnerList.key) private var owners = CoOwnerList()
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var appeared = false
    @State private var accepted = false
    /// Color de la cápsula de arriba, sacado de la parte alta de la foto para que combinen.
    @State private var tint = Theme.green

    /// Foto y nombre del perro que se muestran. Por ahora es Max (la foto del repo); con mascotas
    /// con foto propia vendrá de las de quien invita.
    private static let photo = "max-portrait"
    private static let petName = "Max"
    private static let cardInset: CGFloat = 10

    var body: some View {
        VStack(spacing: 8) {
            header
            card
        }
        .padding(.horizontal, Self.cardInset)
        .padding(.bottom, Self.cardInset)
        // La tarjeta llega hasta el borde de abajo de la pantalla (con el mismo margen que a los lados).
        .ignoresSafeArea(edges: .bottom)
        .background(Color(.systemGroupedBackground).ignoresSafeArea())
        .task {
            if let color = UIImage(named: Self.photo)?.averageColor(in: 0...0.25) {
                tint = Color(uiColor: color)
            }
            // Un instante para que la pantalla ya esté a la vista al sonar.
            try? await Task.sleep(for: .milliseconds(150))
            withAnimation(reduceMotion ? .easeOut(duration: 0.3) : .spring(duration: 0.8, bounce: 0.2)) {
                appeared = true
            }
            SoftChime.shared.play(.appear)
        }
    }

    // MARK: - Encabezado

    private var header: some View {
        HStack {
            Color.clear.frame(width: 36, height: 36)
            Spacer()
            HStack(spacing: 8) {
                Text(verbatim: Self.petName)
                    .font(.system(size: 24, weight: .semibold, design: .rounded))
                IconlyImage(.paw, style: .bold, size: 20)
            }
            .foregroundStyle(.white)
            Spacer()
            Button(action: onSnooze) {
                Image(systemName: "xmark")
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(.white)
                    .frame(width: 36, height: 36)
                    .background(.white.opacity(0.2), in: Circle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Text("Not now"))
        }
        .padding(.horizontal, 18)
        .frame(height: 72)
        .background(tint, in: RoundedRectangle(cornerRadius: 32, style: .continuous))
        .opacity(appeared ? 1 : 0)
        .offset(y: appeared ? 0 : -16)
    }

    // MARK: - Tarjeta con la foto

    private var card: some View {
        Color.clear
            .overlay {
                photo
                    .scaleEffect(appeared ? (accepted ? 1.12 : 1) : 1.15)
                    .allowsHitTesting(false)
            }
            .overlay {
                LinearGradient(stops: [.init(color: .clear, location: 0.35),
                                       .init(color: .black.opacity(0.65), location: 1)],
                               startPoint: .top, endPoint: .bottom)
                    .allowsHitTesting(false)
            }
            .overlay(alignment: .bottom) { content }
            .clipShape(Self.cardShape)
            .contentShape(Self.cardShape)
    }

    /// Abajo sigue la curva de la pantalla del teléfono, separada por el mismo margen de los lados.
    private static let cardShape = UnevenRoundedRectangle(topLeadingRadius: 36, bottomLeadingRadius: 46,
                                                          bottomTrailingRadius: 46, topTrailingRadius: 36,
                                                          style: .continuous)

    @ViewBuilder private var photo: some View {
        if UIImage(named: Self.photo) != nil {
            Image(Self.photo).resizable().scaledToFill()
        } else {
            LinearGradient(colors: [Theme.green, Theme.greenDark], startPoint: .top, endPoint: .bottom)
        }
    }

    private var content: some View {
        VStack(spacing: 14) {
            Text(verbatim: UserProfile.initials(from: invitation.fromName))
                .font(.headline.weight(.bold))
                .foregroundStyle(.white)
                .frame(width: 52, height: 52)
                .background(Theme.green.gradient, in: Circle())
                .overlay(Circle().strokeBorder(.white, lineWidth: 2))
                .scaleEffect(appeared ? 1 : 0.6)
                .opacity(appeared ? 1 : 0)

            VStack(spacing: 8) {
                Text(accepted ? "You're now co-owners" : "\(invitation.fromName) wants to share their pets with you")
                    .font(.system(size: 30, weight: .semibold))
                    .multilineTextAlignment(.center)
                    .contentTransition(.opacity)
                Text(accepted ? "You can now help care for their pets." : "As their \(Text(invitation.relation.title))")
                    .font(.subheadline)
                    .foregroundStyle(.white.opacity(0.85))
                    .contentTransition(.opacity)
            }
            .foregroundStyle(.white)
            .opacity(appeared ? 1 : 0)
            .offset(y: appeared ? 0 : 24)

            VStack(spacing: 4) {
                SlideToConfirm(title: "Slide to accept", action: accept)
                Button("Decline") { respond(.declined) }
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.white.opacity(0.8))
                    .frame(minHeight: 40)
                    .opacity(accepted ? 0 : 1)
            }
            .padding(.top, 10)
            .opacity(appeared ? 1 : 0)
            .offset(y: appeared ? 0 : 60)
        }
        .padding(.horizontal, 22)
        // La tarjeta llega al borde: el contenido queda por encima del indicador de inicio.
        .padding(.bottom, 30)
    }

    // MARK: - Acciones

    private func accept() {
        SoftChime.shared.play(.success)
        withAnimation(.spring(duration: 0.6, bounce: 0.25)) { accepted = true }
        Task {
            try? await Task.sleep(for: .seconds(1.4))
            respond(.accepted)
        }
    }

    private func respond(_ status: CoOwner.Invite) {
        withAnimation(.easeInOut(duration: 0.4)) {
            server.respond(to: invitation.id, with: status)
            // Al aceptar, quien invitó también queda como co-dueño en esta cuenta.
            if status == .accepted {
                owners.save(CoOwner(name: invitation.fromName, relation: invitation.relation.inverse,
                                    accountID: invitation.fromID, invite: .accepted))
            }
        }
    }
}

#Preview {
    InvitationScreen(invitation: Invitation(coOwnerID: UUID(), fromID: "u-jupegro", fromName: "Julio Peguero",
                                            toID: "u-tester", relation: .roommate)) {}
}
