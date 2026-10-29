# Pawkit iOS

Pawkit, app de veterinaria para iOS en Swift + SwiftUI.

Requisitos: Xcode 16+ · iOS 17+

```bash
open Pawkit.xcodeproj
```

## Traducciones

Idiomas: español (base) e inglés. Los textos viven en `Pawkit/Localizable.xcstrings`.

- `Text("...")`, `Button("...")`, títulos, etc. se traducen solos: la clave es el texto en español.
- Para textos en variables usa `LocalizedStringResource`/`LocalizedStringKey`, o `String(localized:)`.
- Nombres propios y números que no se traducen van con `Text(verbatim:)`.
- Al compilar en Xcode, los textos nuevos aparecen en el catálogo para traducirlos al inglés.
- Para probar en inglés: Ajustes › Pawkit › Idioma, o el argumento de arranque `-AppleLanguages (en)`.
