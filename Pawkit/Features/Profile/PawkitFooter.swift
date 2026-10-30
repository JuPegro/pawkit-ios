import SwiftUI

/// Enlaces de la web de Pawkit. Por ahora son direcciones de relleno en pawkit.app.
enum PawkitLinks {
    static let about = URL(string: "https://pawkit.app/about")!
    static let trust = URL(string: "https://pawkit.app/trust")!
    static let help = URL(string: "https://pawkit.app/help")!
    static let shelters = URL(string: "https://pawkit.app/shelters")!
    static let vets = URL(string: "https://pawkit.app/vets")!
    static let shops = URL(string: "https://pawkit.app/shops")!
    static let instagram = URL(string: "https://pawkit.app/instagram")!
}

/// Pie de página al final del formulario de información personal: logo, enlaces en columnas,
/// selector de idioma y créditos.
struct PawkitFooter: View {
    @AppStorage(AppLanguage.key, store: .standard) private var language = ""
    @Environment(\.locale) private var locale

    private let columns = [GridItem(.flexible(), alignment: .topLeading),
                           GridItem(.flexible(), alignment: .topLeading)]

    var body: some View {
        VStack(alignment: .leading, spacing: 28) {
            VStack(alignment: .leading, spacing: 8) {
                PawkitLogo(size: 30, dotColor: .white, showsMark: false,
                           outline: AnyShapeStyle(LinearGradient(colors: [Theme.green, Theme.greenDark],
                                                                 startPoint: .top, endPoint: .bottom)))
                Text("Every pet deserves a home")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            LazyVGrid(columns: columns, alignment: .leading, spacing: 28) {
                column("Learn more", links: [("What is Pawkit?", PawkitLinks.about),
                                             ("Why trust Pawkit?", PawkitLinks.trust),
                                             ("Help center", PawkitLinks.help)])
                column("Get started", links: [("For shelters", PawkitLinks.shelters),
                                              ("For vets", PawkitLinks.vets),
                                              ("For pet shops", PawkitLinks.shops)])
                column("Social", links: [("Instagram", PawkitLinks.instagram)])
                column("Legal", links: [("Terms of Service", LegalLinks.terms),
                                        ("Privacy Policy", LegalLinks.privacy)])
            }

            languageMenu

            HStack {
                Text(verbatim: "© 2026 Pawkit")
                Spacer()
                HStack(spacing: 4) {
                    Text("By")
                    Text(verbatim: "Jupegro")
                        .font(.footnote.weight(.heavy).italic())
                        .foregroundStyle(.primary)
                }
            }
            .font(.footnote)
            .foregroundStyle(.secondary)
        }
        .padding(.horizontal, 16)
        .padding(.top, 32)
        .padding(.bottom, 40)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.systemBackground))
    }

    private func column(_ title: LocalizedStringKey, links: [(LocalizedStringKey, URL)]) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title)
                .font(.subheadline.weight(.semibold))
            ForEach(links.indices, id: \.self) { index in
                Link(links[index].0, destination: links[index].1)
                    .font(.subheadline)
                    .foregroundStyle(.primary)
            }
        }
    }

    /// Mismo selector que Perfil › Idioma, compacto.
    private var languageMenu: some View {
        Menu {
            Picker(selection: Binding(get: { language }, set: { code in
                withAnimation(.snappy) { language = code }
                AppLanguage.apply(code)
            })) {
                Text("Phone language").tag("")
                ForEach(AppLanguage.available, id: \.self) { code in
                    Text(verbatim: AppLanguage.nativeName(code)).tag(code)
                }
            } label: { EmptyView() }
        } label: {
            HStack(spacing: 4) {
                Text(verbatim: AppLanguage.nativeName(language.isEmpty ? currentCode : language))
                Image(systemName: "chevron.down")
                    .font(.caption.weight(.semibold))
            }
            .font(.subheadline)
            .foregroundStyle(.secondary)
        }
        // Sin el verde de acento de la app en la etiqueta del menú.
        .tint(.secondary)
    }

    private var currentCode: String {
        locale.language.languageCode?.identifier ?? "en"
    }
}

#Preview {
    ScrollView { PawkitFooter() }
        .background(Color(.systemGroupedBackground))
}
