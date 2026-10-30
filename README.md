# Pawkit iOS

Pawkit, app de veterinaria para iOS en Swift + SwiftUI.

## Body Analysis

Inicio → menú → **Body Analysis**: registro manual por región del cuerpo de un perro, en tres
vistas (frente, lateral, espalda).

- La ilustración es 100% vectorial (`Assets.xcassets/Anatomy/canine-*-vector`, SVG).
- Las regiones seleccionables (`Features/Home/Anatomy/AnatomyMap.swift`) son contornos
  vectoriales generados desde la silueta de cada vista: cubren todo el cuerpo sin huecos, con
  patas izquierda y derecha por separado.
- Cada guardado crea una revisión (estado, lado, hallazgo, impresión clínica, plan y autor) por
  mascota o como registro de práctica, solo en este dispositivo. La app no genera diagnósticos.
- En Debug, `--preview-anatomy` abre la pantalla directo.

Requisitos: Xcode 16+ · iOS 17+

```bash
open Pawkit.xcodeproj
```

## Traducciones

Idiomas: inglés (base) y español. Los textos viven en `Pawkit/Localizable.xcstrings`.

- `Text("...")`, `Button("...")`, títulos, etc. se traducen solos: la clave es el texto en inglés.
- Para textos en variables usa `LocalizedStringResource`/`LocalizedStringKey`, o `String(localized:)`.
- Nombres propios y números que no se traducen van con `Text(verbatim:)`.
- Al compilar en Xcode, los textos nuevos aparecen en el catálogo para traducirlos al español.
- Para probar en español: Ajustes › Pawkit › Idioma, o el argumento de arranque `-AppleLanguages (es)`.
