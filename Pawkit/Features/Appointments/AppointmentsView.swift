import SwiftUI

struct AppointmentsView: View {
    var body: some View {
        NavigationStack {
            ContentUnavailableView(
                "Sin citas",
                systemImage: "calendar.badge.clock",
                description: Text("Aquí verás tus próximas citas en la veterinaria.")
            )
            .reservesTabBarSpace()
            .navigationTitle("Citas")
        }
    }
}

#Preview {
    AppointmentsView()
}
