import SwiftUI

/// Avatar redondo de una mascota: su foto o, si no tiene, el ícono de su especie.
struct PetAvatar: View {
    let pet: Pet
    var size: CGFloat = 44

    var body: some View {
        Group {
            if let data = pet.photo, let image = UIImage(data: data) {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
                    .allowsHitTesting(false)
            } else {
                Image(systemName: pet.species.symbol)
                    .font(.system(size: size * 0.45))
                    .foregroundStyle(Theme.green)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(Theme.greenLight)
            }
        }
        .frame(width: size, height: size)
        .clipShape(Circle())
        .accessibilityHidden(true)
    }
}
