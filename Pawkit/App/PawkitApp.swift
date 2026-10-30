import SwiftUI

@main
struct PawkitApp: App {
    @State private var petStore = PetStore()
    @State private var cartStore = CartStore()
    @State private var recentlyViewed = RecentlyViewedStore()
    @State private var showsSplash = true
    /// Proveedor con el que se inició sesión; vacío si no hay sesión.
    @AppStorage("signInProvider") private var signInProvider = ""
    /// Idioma elegido en Perfil › Idioma; vacío = el del teléfono.
    @AppStorage(AppLanguage.key) private var language = ""
    /// Cuenta con la que se entró (Apple = Jupegro, Google = cuenta de prueba).
    @AppStorage(AccountSession.accountKey) private var accountID = ""
    /// "Servidor" de invitaciones: si alguien te invitó como co-dueño, se muestra al entrar.
    @AppStorage(InviteServer.key) private var invites = InviteServer()
    /// "Ahora no" en la invitación: se oculta hasta volver a entrar.
    @State private var invitationsSnoozed = false

    var body: some Scene {
        WindowGroup {
            ZStack {
                RootView()
                    .environment(petStore)
                    .environment(cartStore)
                    .environment(recentlyViewed)
                    // Perfil, intereses y co-dueños son de cada cuenta; al cambiar de cuenta la
                    // app se rearma con los datos de la nueva.
                    .defaultAppStorage(AccountSession.store(for: accountID))
                    .id(accountID)

                if signInProvider.isEmpty {
                    LoginView { provider in
                        AccountSession.signIn(with: provider)
                        withAnimation(.easeInOut(duration: 0.35)) { signInProvider = provider.rawValue }
                    }
                    .transition(.opacity)
                }

                // Después del splash, para que la animación de entrada y la campanita se noten.
                if !signInProvider.isEmpty, !showsSplash, !invitationsSnoozed,
                   let invitation = invites.pending(for: accountID).first {
                    InvitationScreen(invitation: invitation) {
                        withAnimation(.easeInOut(duration: 0.35)) { invitationsSnoozed = true }
                    }
                    .defaultAppStorage(AccountSession.store(for: accountID))
                    .id(invitation.id)
                    .transition(.opacity)
                }

                if showsSplash {
                    SplashView { showsSplash = false }
                }
            }
            // Sin barras de scroll en toda la app (listas, scrolls y carruseles).
            .scrollIndicators(.hidden)
            .environment(\.locale, AppLanguage.locale(for: language))
            .onAppear {
                // Sesión de antes de que existieran las cuentas: se asigna la del proveedor.
                if accountID.isEmpty, let provider = SignInProvider(rawValue: signInProvider) {
                    AccountSession.signIn(with: provider)
                }
            }
            .onChange(of: signInProvider) {
                if signInProvider.isEmpty { AccountSession.signOut() }
            }
            .onChange(of: accountID) { invitationsSnoozed = false }
            .animation(.easeInOut(duration: 0.4), value: invites)
        }
    }
}
