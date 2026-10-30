import SwiftUI

/// Páginas legales. Pendiente: reemplazar por las URLs reales de Pawkit.
enum LegalLinks {
    static let terms = URL(string: "https://pawkit.app/terms")!
    static let privacy = URL(string: "https://pawkit.app/privacy")!
}

/// Proveedores de inicio de sesión de Pawkit: solo Apple y Google.
enum SignInProvider: String {
    case apple, google
}

/// Pantalla de inicio de sesión. Fondo: un arco blanco sobre un degradado de verdes, todo
/// desenfocado, para que el verde se funda en blanco hacia abajo.
struct LoginView: View {
    /// Se llama al terminar el inicio de sesión con el proveedor elegido.
    var onSignIn: (SignInProvider) -> Void

    @State private var pending: SignInProvider?

    var body: some View {
        ZStack {
            LoginBackground()

            VStack(spacing: 0) {
                PawkitLogo(size: 46, dotColor: .white, showsMark: false,
                           outline: AnyShapeStyle(LinearGradient(colors: [Theme.green, Theme.greenDark],
                                                                 startPoint: .top, endPoint: .bottom)))
                    .padding(.top, 86)

                Spacer(minLength: 40)

                VStack(spacing: 10) {
                    Text("Every pet deserves a home")
                        .font(.system(size: 34, weight: .heavy, design: .rounded))
                        .multilineTextAlignment(.center)
                    Text("Adopt, care for and shop for your pet, all in one place.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
                .padding(.horizontal, 12)

                VStack(spacing: 12) {
                    providerButton(.apple)
                    providerButton(.google)
                }
                .padding(.top, 28)

                // Más aire abajo: el bloque queda más arriba que el borde inferior.
                Spacer(minLength: 24)
                    .frame(maxHeight: 90)

                Text(legalNotice)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .tint(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.top, 20)
                    .padding(.bottom, 20)
            }
            .padding(.horizontal, 24)
        }
        .sensoryFeedback(.success, trigger: pending)
    }

    /// Aviso legal con "Terms" y "Privacy Policy" como enlaces subrayados.
    private var legalNotice: AttributedString {
        var text = AttributedString(localized: "By continuing you agree to our [Terms](\(LegalLinks.terms)) and [Privacy Policy](\(LegalLinks.privacy)).")
        for run in text.runs where run.link != nil {
            text[run.range].underlineStyle = .single
            text[run.range].inlinePresentationIntent = .stronglyEmphasized
        }
        return text
    }

    @ViewBuilder
    private func providerButton(_ provider: SignInProvider) -> some View {
        let isPending = pending == provider
        Button {
            signIn(with: provider)
        } label: {
            HStack(spacing: 10) {
                if isPending {
                    ProgressView()
                        .tint(provider == .apple ? .white : .primary)
                } else {
                    switch provider {
                    case .apple:
                        Image(systemName: "apple.logo")
                            .font(.title3)
                    case .google:
                        Image("google-logo")
                            .resizable()
                            .frame(width: 20, height: 20)
                    }
                }
                Text(provider == .apple ? "Continue with Apple" : "Continue with Google")
                    .font(.headline)
            }
            .foregroundStyle(provider == .apple ? .white : .primary)
            .frame(maxWidth: .infinity)
            .frame(height: 54)
            .background(provider == .apple ? Color.black : Color.white, in: Capsule())
            .overlay {
                // Google: borde gris más marcado y sombra suave para separarlo del fondo claro.
                if provider == .google {
                    Capsule().strokeBorder(Color.black.opacity(0.14), lineWidth: 1)
                }
            }
            .shadow(color: .black.opacity(provider == .google ? 0.08 : 0), radius: 10, y: 3)
        }
        .buttonStyle(.plain)
        .disabled(pending != nil)
    }

    /// Por ahora simula el inicio de sesión. La integración real necesita la capacidad
    /// "Sign in with Apple" (cuenta de desarrollador) y el SDK de Google Sign-In con su client ID.
    private func signIn(with provider: SignInProvider) {
        pending = provider
        Task {
            try? await Task.sleep(for: .milliseconds(700))
            onSignIn(provider)
            pending = nil
        }
    }
}

/// Forma → degradado → desenfoque: un arco blanco sobre franjas verdes, desenfocado.
private struct LoginBackground: View {
    private static let greens: [Color] = [
        Color(red: 0.62, green: 0.86, blue: 0.80),
        Color(red: 0.80, green: 0.94, blue: 0.84),
        Color(red: 0.86, green: 0.95, blue: 0.68),
        Color(red: 0.55, green: 0.82, blue: 0.62),
        Color(red: 0.72, green: 0.90, blue: 0.86),
    ]

    var body: some View {
        ZStack {
            LinearGradient(colors: Self.greens, startPoint: .leading, endPoint: .trailing)
            // Solo el arco se desenfoca: su borde se funde con los verdes.
            ArchShape()
                .fill(.white)
                .blur(radius: 60)
            // Base blanca para que el desenfoque no deje ver verde en las esquinas de abajo.
            LinearGradient(stops: [
                .init(color: .white.opacity(0), location: 0.55),
                .init(color: .white, location: 0.8),
            ], startPoint: .top, endPoint: .bottom)
        }
        .ignoresSafeArea()
    }
}

/// Arco con forma de parábola que nace en las esquinas inferiores y llega a ~40% de la altura.
private struct ArchShape: Shape {
    var peak: CGFloat = 0.38

    func path(in rect: CGRect) -> Path {
        // En una curva cuadrática el punto más alto es (inicio + 2·control + fin) / 4.
        let control = 2 * (rect.height * peak) - rect.height
        var path = Path()
        path.move(to: CGPoint(x: rect.minX - rect.width * 0.12, y: rect.maxY))
        path.addQuadCurve(to: CGPoint(x: rect.maxX + rect.width * 0.12, y: rect.maxY),
                          control: CGPoint(x: rect.midX, y: control))
        path.closeSubpath()
        return path
    }
}

#Preview {
    LoginView { _ in }
}
