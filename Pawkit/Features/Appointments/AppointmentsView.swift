import SwiftUI

struct AppointmentsView: View {
    var body: some View {
        NavigationStack {
            ContentUnavailableView(
                "No appointments",
                systemImage: "calendar.badge.clock",
                description: Text("Your upcoming vet appointments will show up here.")
            )
            .reservesTabBarSpace()
            .navigationTitle("Appointments")
            .tabBarRoot()
        }
    }
}

#Preview {
    AppointmentsView()
}
