import SwiftUI

struct UpcomingAppointmentsSection: View {
    let visits: [UpcomingVisit]
    let pets: [Pet]
    let onSeeAll: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 12) {
                Text("Upcoming appointments")
                    .font(.title3.weight(.semibold))
                    .accessibilityAddTraits(.isHeader)
                Spacer(minLength: 8)
                Button(action: onSeeAll) {
                    HStack(spacing: 6) {
                        Text(LocalizedStringResource("appointments.seeAll", defaultValue: "See all"))
                        Image(systemName: "chevron.right")
                            .font(.subheadline.weight(.semibold))
                    }
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(.primary)
                    .frame(minHeight: 44)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("See all appointments")
            }

            VStack(spacing: 22) {
                ForEach(visits) { visit in
                    UpcomingAppointmentRow(visit: visit, pets: pets)
                }
            }
        }
    }
}

private struct UpcomingAppointmentRow: View {
    @Environment(\.dynamicTypeSize) private var dynamicType
    let visit: UpcomingVisit
    let pets: [Pet]

    private var pet: Pet? { pets.first { $0.name == visit.petName } }
    private var tagStyle: (fill: Color, text: Color) {
        let index = pets.firstIndex { $0.name == visit.petName }
            ?? (visit.petName == HomeAgenda.fallbackNames.1 ? 1 : 0)
        return index.isMultiple(of: 2)
            ? (Theme.greenLight, Theme.greenDark)
            : (Color(red: 0.86, green: 0.95, blue: 0.93), Color(red: 0.05, green: 0.45, blue: 0.42))
    }

    var body: some View {
        Group {
            if dynamicType.isAccessibilitySize {
                VStack(alignment: .leading, spacing: 10) {
                    HStack(alignment: .top, spacing: 14) {
                        avatar
                        visitDescription
                    }
                    HStack {
                        date
                        Spacer()
                        petTag
                    }
                }
            } else {
                HStack(spacing: 14) {
                    avatar
                    visitDescription
                        .layoutPriority(1)
                    Spacer(minLength: 4)
                    VStack(alignment: .trailing, spacing: 6) {
                        date
                        petTag
                    }
                    .fixedSize(horizontal: true, vertical: false)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }

    private var visitDescription: some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(visit.title)
                .font(.body.weight(.semibold))
                .lineLimit(dynamicType.isAccessibilitySize ? nil : 1)
                .minimumScaleFactor(0.9)
            Text(verbatim: visit.vet)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .lineLimit(dynamicType.isAccessibilitySize ? nil : 1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var date: some View {
        Text(visit.date, format: .dateTime.month(.abbreviated).day())
            .font(.subheadline)
            .foregroundStyle(.secondary)
            .fixedSize(horizontal: true, vertical: false)
    }

    private var petTag: some View {
        Text(verbatim: visit.petName)
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(tagStyle.text)
            .lineLimit(1)
            .padding(.horizontal, 12)
            .padding(.vertical, 4)
            .background(tagStyle.fill, in: Capsule())
            .frame(maxWidth: 112, alignment: .trailing)
    }

    @ViewBuilder private var avatar: some View {
        Group {
            if let pet, pet.photo != nil {
                PetAvatar(pet: pet, size: 56)
                    .overlay(Circle().strokeBorder(.white, lineWidth: 1.5))
                    .cardStyle(in: Circle(), border: .clear)
            } else {
                Image(systemName: visit.symbol)
                    .font(.system(size: 21, weight: .medium))
                    .foregroundStyle(Theme.green)
                    .frame(width: 56, height: 56)
                    .background(Theme.greenLight, in: Circle())
            }
        }
        .accessibilityHidden(true)
    }
}

struct UpcomingAppointmentsView: View {
    @Environment(\.dismiss) private var dismiss
    let visits: [UpcomingVisit]
    let pets: [Pet]

    var body: some View {
        NavigationStack {
            List(visits) { visit in
                UpcomingAppointmentRow(visit: visit, pets: pets)
                    .padding(.vertical, 8)
                    .listRowSeparator(.hidden)
                    .listRowBackground(Color.clear)
            }
            .listStyle(.plain)
            .scrollContentBackground(.hidden)
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Appointments")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } }
            }
        }
        .tint(Theme.green)
    }
}

#Preview {
    UpcomingAppointmentsSection(visits: HomeAgenda.visits(for: PetStore.preview.pets),
                                pets: PetStore.preview.pets, onSeeAll: {})
        .padding(16)
}
