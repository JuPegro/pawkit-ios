import SwiftUI

enum Theme {
    static let green = Color(red: 0.09, green: 0.62, blue: 0.36)
    static let greenDark = Color(red: 0.04, green: 0.42, blue: 0.24)
    static let greenLight = Color(red: 0.90, green: 0.97, blue: 0.92)
    static let highlight = Color(red: 1.00, green: 0.84, blue: 0.20)
}

extension Decimal {
    /// Monto en pesos dominicanos sin decimales, p. ej. "RD$1,250".
    /// Usa el formato dominicano sin importar el idioma de la app.
    var pesos: String {
        "RD$" + formatted(.number.precision(.fractionLength(0)).locale(Locale(identifier: "es_DO")))
    }
}
