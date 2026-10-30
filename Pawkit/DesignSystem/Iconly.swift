import SwiftUI

/// Íconos de Iconly v2 Essential (set gratuito, vía el paquete react-iconly con licencia MIT).
/// `paw` no existe en Iconly: está dibujado a mano con el mismo trazo de 1.5.
/// `cartSolid` es `buy` sin la raya interior, para poner el contador dentro (solo en Bold).
/// `logout` es la variante Curved de Iconly; `logout` y `edit` solo existen en Light y `send` solo en Bold.
enum Iconly: String {
    case home, paw, calendar, user, buy, cartSolid, notification, search, camera, location
    case discount, bag, ticketStar, star, shieldDone, activity, chat, heart
    case chevronRight, arrowRight, logout, edit, send

    enum Style: String {
        case light, bold
    }
}

struct IconlyImage: View {
    let icon: Iconly
    var style: Iconly.Style = .light
    var size: CGFloat = 24

    init(_ icon: Iconly, style: Iconly.Style = .light, size: CGFloat = 24) {
        self.icon = icon
        self.style = style
        self.size = size
    }

    var body: some View {
        Image("\(icon.rawValue)-\(style.rawValue)")
            .renderingMode(.template)
            .resizable()
            .scaledToFit()
            .frame(width: size, height: size)
            .accessibilityHidden(true)
    }
}
