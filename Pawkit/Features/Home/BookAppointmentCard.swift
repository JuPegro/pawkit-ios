import SwiftUI

struct BookAppointmentCard: View {
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.dynamicTypeSize) private var dynamicType
    let action: () -> Void

    private var backgroundColors: [Color] {
        colorScheme == .dark
            ? [Theme.greenDark.opacity(0.4), Color(.secondarySystemGroupedBackground)]
            : [Theme.greenLight, Color(.systemBackground)]
    }

    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Image(systemName: "calendar.badge.plus")
                    .font(.system(size: 23, weight: .medium))
                    .foregroundStyle(Theme.green)
                    .frame(width: 48, height: 48)
                    .background(Color(.systemBackground), in: RoundedRectangle(cornerRadius: 16))
                    .shadow(color: Theme.green.opacity(0.07), radius: 8, y: 3)
                    .accessibilityHidden(true)

                VStack(alignment: .leading, spacing: 5) {
                    Text("Book an appointment")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(colorScheme == .dark ? Theme.greenLight : Theme.greenDark)
                        .fixedSize(horizontal: false, vertical: true)
                    Text("Check-ups, vaccines & more")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                if !dynamicType.isAccessibilitySize {
                    Image(systemName: "arrow.right")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(width: 32, height: 32)
                        .background(Theme.green, in: Circle())
                        .accessibilityHidden(true)
                }
            }
            .padding(16)
            .frame(maxWidth: .infinity, minHeight: 92, alignment: .leading)
            .background(LinearGradient(colors: backgroundColors, startPoint: .leading, endPoint: .trailing))
            .cardStyle(in: RoundedRectangle(cornerRadius: 22, style: .continuous),
                       border: Theme.green.opacity(0.2))
            .contentShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        }
        .buttonStyle(AppointmentCardButtonStyle())
        .accessibilityLabel("Book an appointment")
    }
}

private struct AppointmentCardButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .opacity(configuration.isPressed ? 0.92 : 1)
            .animation(.easeOut(duration: 0.15), value: configuration.isPressed)
    }
}

#Preview {
    BookAppointmentCard(action: {})
        .padding(16)
        .background(Color(.systemGroupedBackground))
}
