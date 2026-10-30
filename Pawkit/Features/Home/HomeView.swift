import SwiftUI

/// Inicio: por ahora solo el encabezado (avatar, logo y notificaciones) mientras se diseña su
/// contenido. La tienda de antes vive en la pestaña Tienda.
struct HomeView: View {
    /// Ruta de navegación: el avatar empuja el Perfil y, desde él, sus páginas.
    @State private var path = NavigationPath()

    var body: some View {
        NavigationStack(path: $path) {
            ScrollView {
                VStack(spacing: 22) {
                    header
                    ContentUnavailableView {
                        Label {
                            Text("Home")
                        } icon: {
                            IconlyImage(.home, style: .bold, size: 44)
                                .foregroundStyle(Theme.green)
                        }
                    } description: {
                        Text("Your home is coming soon.")
                    }
                    .padding(.top, 80)
                }
            }
            .background(alignment: .top) {
                HomeBackground()
                    .frame(height: 900)
                    .padding(.top, -260)
                    .allowsHitTesting(false)
            }
            .background(Color(.systemGroupedBackground))
            .reservesTabBarSpace()
            .toolbar(.hidden, for: .navigationBar)
            .tabBarRoot(pushed: !path.isEmpty)
            .navigationDestination(for: SettingsPage.self) { $0.destination }
        }
    }

    private var header: some View {
        HStack {
            Button { path.append(SettingsPage.profile) } label: { UserAvatar(size: 38) }
                .buttonStyle(.plain)
            Spacer()
            PawkitLogo(size: 30, dotColor: .white, showsMark: false,
                       outline: AnyShapeStyle(LinearGradient(colors: [Theme.green, Theme.greenDark],
                                                             startPoint: .top, endPoint: .bottom)))
            Spacer()
            IconlyImage(.notification, style: .bold, size: 20)
                .foregroundStyle(.primary)
                .frame(width: 38, height: 38)
                .background(Color(.systemBackground))
                .cardStyle(in: Circle(), border: .white, borderWidth: 1.5)
                .accessibilityLabel(Text("Notifications"))
        }
        .padding(.horizontal, 16)
        .padding(.top, 4)
    }
}

#Preview {
    HomeView()
        .environment(PetStore.preview)
        .environment(CartStore())
        .environment(RecentlyViewedStore())
}
