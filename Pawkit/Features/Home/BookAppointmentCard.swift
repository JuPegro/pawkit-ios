import SwiftUI

struct BookAppointmentCard: View {
    @Environment(\.dynamicTypeSize) private var dynamicType
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 4) {
                description
                    .padding(.vertical, 18)
                    .padding(.leading, 18)
                if !dynamicType.isAccessibilitySize {
                    Image(decorative: "booking-pets")
                        .renderingMode(.original)
                        .resizable()
                        .scaledToFit()
                        .frame(width: 116, height: 108, alignment: .bottom)
                        .padding(.trailing, 6)
                }
            }
            .padding(.trailing, dynamicType.isAccessibilitySize ? 18 : 0)
            .frame(maxWidth: .infinity, minHeight: 108, alignment: .leading)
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
            Text("Schedule a new visit for your pet.")
                .font(.caption)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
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
