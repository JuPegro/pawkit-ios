import SwiftUI

struct BookAppointmentCard: View {
    @Environment(\.dynamicTypeSize) private var dynamicType
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Group {
                if dynamicType.isAccessibilitySize {
                    VStack(alignment: .leading, spacing: 14) {
                        description
                        bookingLabel
                    }
                } else {
                    HStack(spacing: 14) {
                        description
                        bookingLabel
                    }
                }
            }
            .padding(18)
            .frame(maxWidth: .infinity, minHeight: 100, alignment: .leading)
            .background(Color(.systemBackground))
            .cardStyle(cornerRadius: 22)
            .contentShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        }
        .buttonStyle(AppointmentCardButtonStyle())
        .accessibilityLabel("Book an appointment")
    }

    private var description: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Book an appointment")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.primary)
                .fixedSize(horizontal: false, vertical: true)
            Text("Check-ups, vaccines & more")
                .font(.caption)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var bookingLabel: some View {
        Text("Book")
            .font(.caption.weight(.semibold))
            .foregroundStyle(.white)
            .padding(.horizontal, 18)
            .frame(minHeight: 40)
            .background(Theme.green, in: Capsule())
            .fixedSize(horizontal: true, vertical: false)
            .accessibilityHidden(true)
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
