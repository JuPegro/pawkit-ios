import SwiftUI

enum Theme {
    static let green = Color(red: 0.09, green: 0.62, blue: 0.36)
    static let greenDark = Color(red: 0.04, green: 0.42, blue: 0.24)
    static let greenLight = Color(red: 0.90, green: 0.97, blue: 0.92)
    static let highlight = Color(red: 1.00, green: 0.84, blue: 0.20)
}

extension Decimal {
    /// Monto en dólares, p. ej. "$25.00". Por ahora la app trabaja en USD y usa el formato de
    /// EE. UU. sin importar el idioma.
    var dollars: String {
        formatted(.currency(code: "USD").locale(Locale(identifier: "en_US")))
    }
}
