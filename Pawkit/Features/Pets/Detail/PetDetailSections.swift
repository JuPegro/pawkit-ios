import Charts
import SwiftUI

private extension Date {
    var shortDay: Text {
        Text(self, format: .dateTime.day().month(.abbreviated).year())
    }

    var dayMonth: Text {
        Text(self, format: .dateTime.day().month(.abbreviated))
    }
}

private extension Decimal {
    var doubleValue: Double { (self as NSDecimalNumber).doubleValue }
}

// MARK: - Datos básicos

struct OverviewSection: View {
    let pet: FeedPet
    let profile: AdoptionProfile

    private var condition: Text {
        if let finding = profile.labTests.first(where: { !$0.isClear }) {
            Text(finding.result)
        } else {
            Text("None recorded")
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            DetailSectionHeader("At a glance")
            WhiteCard {
                VStack(alignment: .leading, spacing: 16) {
                    Text("\(Text(pet.sex.title)) · \(Text("\(pet.ageInYears) years")) · \(Text("Born \(profile.birthDate.shortDay)")) · \(Text(profile.isNeutered ? "Neutered" : "Not neutered"))")
                        .font(.subheadline)
                        .foregroundStyle(DetailPalette.secondaryText)

                    HStack(spacing: 0) {
                        InfoColumn(label: Text("Last weight · \(profile.lastCheckup.dayMonth)"),
                                   value: Text(Measurement(value: profile.weightKilograms, unit: UnitMass.kilograms),
                                               format: .measurement(width: .abbreviated)))
                        Rectangle().fill(DetailPalette.hairline).frame(width: 1, height: 36)
                        InfoColumn(label: Text("Conditions on file"), value: condition)
                            .padding(.leading, 16)
                    }
                    .padding(14)
                    .background(DetailPalette.fill, in: RoundedRectangle(cornerRadius: 16, style: .continuous))

                    HStack(alignment: .top, spacing: 12) {
                        InfoColumn(label: Text("Size"), value: Text(pet.size.title))
                        InfoColumn(label: Text("Coat"), value: Text(profile.coat))
                        InfoColumn(label: Text("Color"), value: Text(profile.color))
                    }

                    Divider().overlay(DetailPalette.hairline)

                    Text("At the shelter since \(profile.arrivedOn.shortDay)")
                        .font(.caption)
                        .foregroundStyle(DetailPalette.secondaryText)
                }
            }
        }
    }
}

// MARK: - Galería

struct GallerySection: View {
    let profile: AdoptionProfile

    @State private var videoOnScreen = false
    @Environment(\.isTabActive) private var isTabActive
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        VStack(spacing: 10) {
            HStack(spacing: 10) {
                photo(profile.photos[0])
                    .frame(height: 320)
                VStack(spacing: 10) {
                    photo(profile.photos[1])
                    photo(profile.photos[2])
                }
                .frame(height: 320)
            }

            if let video = profile.playVideo {
                LoopingVideoView(resource: video,
                                 isPlaying: videoOnScreen && isTabActive && scenePhase == .active)
                    .frame(height: 440)
                    .frame(maxWidth: .infinity)
                    .overlay(alignment: .topLeading) {
                        Text("Video")
                            .font(.caption.weight(.bold))
                            .textCase(.uppercase)
                            .tracking(0.6)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(.black.opacity(0.45), in: Capsule())
                            .padding(14)
                    }
                    .overlay(alignment: .bottomLeading) {
                        caption(title: "Playtime", detail: "Fetch, jumps and zero chill")
                    }
                    .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
                    .tracksOnScreen($videoOnScreen, threshold: 0.4)
            }

            photo(profile.photos[3])
                .frame(height: 230)
                .overlay(alignment: .bottomLeading) {
                    caption(title: "Gentle with kids", detail: "Here with Sofía, a shelter volunteer")
                }
                .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
        }
        .foregroundStyle(.white)
    }

    private func photo(_ name: String) -> some View {
        Color.clear
            .overlay {
                Image(name)
                    .resizable()
                    .scaledToFill()
            }
            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
            .accessibilityHidden(true)
    }

    private func caption(title: LocalizedStringKey, detail: LocalizedStringKey) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title).font(.headline)
            Text(detail).font(.subheadline).opacity(0.8)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .padding(.top, 30)
        .background(LinearGradient(colors: [.clear, .black.opacity(0.6)], startPoint: .top, endPoint: .bottom))
    }
}

// MARK: - Salud

struct HealthSection: View {
    let profile: AdoptionProfile

    private let columns = [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)]

    var body: some View {
        VStack(alignment: .leading, spacing: 28) {
            VStack(alignment: .leading, spacing: 10) {
                DetailSectionHeader("Vaccinations",
                                    trailing: Text("Last check-up \(profile.lastCheckup.dayMonth)"))
                WhiteCard(padding: 0) {
                    VStack(spacing: 0) {
                        ForEach(profile.vaccines) { vaccine in
                            vaccineRow(vaccine)
                            if vaccine.id != profile.vaccines.last?.id {
                                Divider().overlay(DetailPalette.hairline).padding(.leading, 16)
                            }
                        }
                    }
                }
            }

            VStack(alignment: .leading, spacing: 10) {
                DetailSectionHeader("Lab results", trailing: Text(verbatim: profile.clinic))
                WhiteCard {
                    VStack(alignment: .leading, spacing: 14) {
                        LazyVGrid(columns: columns, spacing: 10) {
                            ForEach(profile.labTests) { test in
                                VStack(alignment: .leading, spacing: 6) {
                                    Text(test.name)
                                        .font(.caption)
                                        .foregroundStyle(DetailPalette.secondaryText)
                                        .lineLimit(1)
                                    HStack(spacing: 6) {
                                        Circle()
                                            .fill(test.isClear ? DetailPalette.positive : DetailPalette.warning)
                                            .frame(width: 7, height: 7)
                                        Text(test.result).font(.subheadline.weight(.semibold))
                                    }
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(12)
                                .background(DetailPalette.fill, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                                .accessibilityElement(children: .combine)
                            }
                        }

                        FlowLayout(spacing: 8) {
                            if profile.isNeutered { flag(Text("Neutered")) }
                            if let microchip = profile.microchip {
                                flag(Text("Microchip \(microchip)"))
                            }
                            flag(Text("Dewormed \(profile.dewormedOn.dayMonth)"))
                        }

                        Divider().overlay(DetailPalette.hairline)

                        Text("Reviewed by \(profile.vet)")
                            .font(.caption)
                            .foregroundStyle(DetailPalette.secondaryText)
                    }
                }
            }
        }
    }

    private func vaccineRow(_ vaccine: AdoptionProfile.Vaccine) -> some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 4) {
                Text(vaccine.name).font(.subheadline.weight(.semibold))
                Text("Given \(vaccine.appliedOn.shortDay)")
                    .font(.caption)
                    .foregroundStyle(DetailPalette.secondaryText)
            }
            Spacer(minLength: 12)
            VStack(alignment: .trailing, spacing: 4) {
                Text("Due \(vaccine.nextDue.shortDay)")
                    .font(.subheadline)
                status(of: vaccine)
                    .font(.caption.weight(.semibold))
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder
    private func status(of vaccine: AdoptionProfile.Vaccine) -> some View {
        switch vaccine.status {
        case .upToDate: Text("Current").foregroundStyle(DetailPalette.positive)
        case .dueSoon: Text("Due soon").foregroundStyle(DetailPalette.warning)
        case .overdue: Text("Overdue").foregroundStyle(DetailPalette.negative)
        }
    }

    private func flag(_ text: Text) -> some View {
        HStack(spacing: 6) {
            Image(systemName: "checkmark")
                .font(.caption2.weight(.bold))
                .foregroundStyle(DetailPalette.positive)
            text.font(.caption.weight(.semibold))
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 7)
        .background(DetailPalette.fill, in: Capsule())
    }
}

// MARK: - Peso

struct WeightSection: View {
    let profile: AdoptionProfile

    private var change: Double {
        guard profile.weightHistory.count > 1 else { return 0 }
        let last = profile.weightHistory[profile.weightHistory.count - 1].kilograms
        let previous = profile.weightHistory[profile.weightHistory.count - 2].kilograms
        return last - previous
    }

    private var range: String {
        "\(profile.healthyWeight.lowerBound.formatted())–\(profile.healthyWeight.upperBound.formatted())"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            DetailSectionHeader("Weight over time", trailing: Text("Healthy \(range) kg"))
            WhiteCard {
                VStack(alignment: .leading, spacing: 16) {
                    HStack(alignment: .firstTextBaseline, spacing: 6) {
                        Text(profile.weightKilograms.formatted(.number.precision(.fractionLength(1))))
                            .font(.system(size: 40, weight: .semibold, design: .rounded))
                            .monospacedDigit()
                        Text(verbatim: "kg")
                            .font(.subheadline)
                            .foregroundStyle(DetailPalette.secondaryText)
                        Spacer()
                        Text("\(change.formatted(.number.precision(.fractionLength(1)).sign(strategy: .always()))) kg since last month")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(DetailPalette.positive)
                    }

                    Chart {
                        if let first = profile.weightHistory.first, let last = profile.weightHistory.last {
                            RectangleMark(
                                xStart: .value("Start", first.date),
                                xEnd: .value("End", last.date),
                                yStart: .value("Minimum", profile.healthyWeight.lowerBound),
                                yEnd: .value("Maximum", profile.healthyWeight.upperBound)
                            )
                            .foregroundStyle(DetailPalette.positive.opacity(0.1))
                        }
                        ForEach(profile.weightHistory) { point in
                            LineMark(x: .value("Month", point.date), y: .value("Weight", point.kilograms))
                                .interpolationMethod(.catmullRom)
                                .lineStyle(StrokeStyle(lineWidth: 3, lineCap: .round))
                                .foregroundStyle(DetailPalette.gold)
                            PointMark(x: .value("Month", point.date), y: .value("Weight", point.kilograms))
                                .symbolSize(28)
                                .foregroundStyle(DetailPalette.gold)
                        }
                    }
                    .chartYScale(domain: 26...35)
                    .chartXAxis {
                        AxisMarks(values: .stride(by: .month, count: 2)) {
                            AxisValueLabel(format: .dateTime.month(.abbreviated))
                                .foregroundStyle(DetailPalette.secondaryText)
                        }
                    }
                    .chartYAxis {
                        AxisMarks(position: .leading, values: [27, 30, 33]) {
                            AxisGridLine().foregroundStyle(DetailPalette.hairline)
                            AxisValueLabel().foregroundStyle(DetailPalette.secondaryText)
                        }
                    }
                    .frame(height: 170)

                    Divider().overlay(DetailPalette.hairline)

                    Text("Within the healthy range for his size")
                        .font(.caption)
                        .foregroundStyle(DetailPalette.secondaryText)
                        .frame(maxWidth: .infinity)
                }
            }
        }
    }
}

// MARK: - Cuidados y costos

struct CareSection: View {
    let profile: AdoptionProfile

    private let columns = [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)]

    var body: some View {
        VStack(alignment: .leading, spacing: 28) {
            VStack(alignment: .leading, spacing: 10) {
                DetailSectionHeader("Daily care")
                LazyVGrid(columns: columns, spacing: 12) {
                    ForEach(profile.care) { need in
                        WhiteCard {
                            VStack(alignment: .leading, spacing: 10) {
                                IconlyImage(need.icon, style: .bold, size: 22)
                                    .foregroundStyle(DetailPalette.gold)
                                Text(need.title)
                                    .font(.caption)
                                    .foregroundStyle(DetailPalette.secondaryText)
                                Text(need.value)
                                    .font(.title3.weight(.semibold))
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.8)
                                Text(need.detail)
                                    .font(.caption)
                                    .foregroundStyle(DetailPalette.secondaryText)
                                    .lineLimit(2, reservesSpace: true)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                        }
                        .accessibilityElement(children: .combine)
                    }
                }
            }

            VStack(alignment: .leading, spacing: 10) {
                DetailSectionHeader("Monthly costs", trailing: Text("\(profile.monthlyTotal.pesos) per month"))
                WhiteCard {
                    HStack(alignment: .center, spacing: 20) {
                        Chart(profile.monthlyCosts) { cost in
                            SectorMark(angle: .value("Amount", cost.amount.doubleValue),
                                       innerRadius: .ratio(0.64),
                                       angularInset: 2)
                                .cornerRadius(4)
                                .foregroundStyle(cost.color)
                        }
                        .chartLegend(.hidden)
                        .frame(width: 128, height: 128)
                        .overlay {
                            VStack(spacing: 0) {
                                Text(verbatim: profile.monthlyTotal.pesos)
                                    .font(.subheadline.weight(.semibold))
                                    .monospacedDigit()
                                Text("per month")
                                    .font(.caption2)
                                    .foregroundStyle(DetailPalette.secondaryText)
                            }
                        }

                        VStack(alignment: .leading, spacing: 10) {
                            ForEach(profile.monthlyCosts) { cost in
                                HStack(spacing: 8) {
                                    Circle().fill(cost.color).frame(width: 8, height: 8)
                                    Text(cost.category).font(.caption)
                                    Spacer(minLength: 4)
                                    Text(verbatim: cost.amount.pesos)
                                        .font(.caption.weight(.semibold))
                                        .monospacedDigit()
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}

// MARK: - Personalidad

struct PersonalitySection: View {
    let profile: AdoptionProfile

    private let columns = [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)]

    var body: some View {
        VStack(alignment: .leading, spacing: 28) {
            VStack(alignment: .leading, spacing: 10) {
                DetailSectionHeader("Personality")
                WhiteCard {
                    VStack(alignment: .leading, spacing: 16) {
                        VStack(spacing: 12) {
                            ForEach(profile.traits) { trait in
                                HStack {
                                    Text(trait.name).font(.subheadline.weight(.medium))
                                    Spacer()
                                    HStack(spacing: 4) {
                                        ForEach(1...5, id: \.self) { level in
                                            Capsule()
                                                .fill(level <= trait.level ? DetailPalette.gold : DetailPalette.hairline)
                                                .frame(width: 26, height: 8)
                                        }
                                    }
                                }
                                .accessibilityElement(children: .ignore)
                                .accessibilityLabel(Text(trait.name))
                                .accessibilityValue(Text("\(trait.level) of 5"))
                            }
                        }

                        Divider().overlay(DetailPalette.hairline)

                        VStack(alignment: .leading, spacing: 10) {
                            DetailLabel("Knows how to")
                            FlowLayout(spacing: 8) {
                                ForEach(Array(profile.skills.enumerated()), id: \.offset) { _, skill in
                                    Text(skill)
                                        .font(.caption.weight(.semibold))
                                        .padding(.horizontal, 10)
                                        .padding(.vertical, 7)
                                        .background(DetailPalette.fill, in: Capsule())
                                }
                            }
                        }
                    }
                }
            }

            VStack(alignment: .leading, spacing: 10) {
                DetailSectionHeader("Gets along with")
                LazyVGrid(columns: columns, spacing: 12) {
                    ForEach(profile.compatibility) { item in
                        compatibilityTile(item)
                    }
                }
            }
        }
    }

    private func compatibilityTile(_ item: AdoptionProfile.Compatibility) -> some View {
        let (symbol, color): (String, Color) = switch item.verdict {
        case .yes: ("checkmark", DetailPalette.positive)
        case .caution: ("exclamationmark", DetailPalette.warning)
        case .no: ("xmark", DetailPalette.negative)
        }
        return WhiteCard {
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text(item.subject).font(.subheadline.weight(.semibold))
                    Spacer()
                    Image(systemName: symbol)
                        .font(.caption.weight(.bold))
                        .foregroundStyle(color)
                        .frame(width: 22, height: 22)
                        .background(color.opacity(0.14), in: Circle())
                }
                Text(item.note)
                    .font(.caption)
                    .foregroundStyle(DetailPalette.secondaryText)
                    .lineLimit(2, reservesSpace: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Adopción

struct AdoptionSection: View {
    let pet: FeedPet
    let profile: AdoptionProfile
    @Binding var applicationStarted: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 28) {
            VStack(alignment: .leading, spacing: 10) {
                DetailSectionHeader("How to adopt \(pet.name)")
                WhiteCard {
                    VStack(alignment: .leading, spacing: 14) {
                        HStack(alignment: .firstTextBaseline) {
                            DetailLabel("Adoption fee")
                            Spacer()
                            Text(verbatim: profile.fee.pesos)
                                .font(.title2.weight(.semibold))
                                .monospacedDigit()
                        }
                        FlowLayout(spacing: 8) {
                            ForEach(Array(profile.feeIncludes.enumerated()), id: \.offset) { _, item in
                                HStack(spacing: 6) {
                                    Image(systemName: "checkmark")
                                        .font(.caption2.weight(.bold))
                                        .foregroundStyle(DetailPalette.positive)
                                    Text(item).font(.caption.weight(.semibold))
                                }
                                .padding(.horizontal, 10)
                                .padding(.vertical, 7)
                                .background(DetailPalette.fill, in: Capsule())
                            }
                        }
                    }
                }
            }

            VStack(alignment: .leading, spacing: 10) {
                DetailSectionHeader("Steps")
                WhiteCard {
                    VStack(alignment: .leading, spacing: 0) {
                        ForEach(Array(profile.steps.enumerated()), id: \.element.id) { index, step in
                            HStack(alignment: .top, spacing: 14) {
                                VStack(spacing: 0) {
                                    Text(verbatim: "\(index + 1)")
                                        .font(.caption.weight(.bold))
                                        .foregroundStyle(index == 0 ? .white : .primary)
                                        .frame(width: 26, height: 26)
                                        .background(index == 0 ? DetailPalette.gold : DetailPalette.hairline, in: Circle())
                                    if index < profile.steps.count - 1 {
                                        Rectangle()
                                            .fill(DetailPalette.hairline)
                                            .frame(width: 2)
                                            .frame(maxHeight: .infinity)
                                    }
                                }
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(step.title).font(.subheadline.weight(.semibold))
                                    Text(step.detail)
                                        .font(.caption)
                                        .foregroundStyle(DetailPalette.secondaryText)
                                }
                                .padding(.bottom, index < profile.steps.count - 1 ? 18 : 0)
                            }
                            .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }
            }

            VStack(alignment: .leading, spacing: 10) {
                DetailSectionHeader("You'll need")
                WhiteCard(padding: 0) {
                    VStack(spacing: 0) {
                        ForEach(Array(profile.requirements.enumerated()), id: \.offset) { index, requirement in
                            HStack(spacing: 12) {
                                Image(systemName: "checkmark.circle")
                                    .foregroundStyle(DetailPalette.gold)
                                Text(requirement).font(.subheadline)
                                Spacer()
                            }
                            .padding(.horizontal, 16)
                            .padding(.vertical, 14)
                            if index < profile.requirements.count - 1 {
                                Divider().overlay(DetailPalette.hairline).padding(.leading, 46)
                            }
                        }
                    }
                }
            }

            StartAdoptionButton(isStarted: $applicationStarted, fullWidth: true)

            VStack(alignment: .leading, spacing: 10) {
                DetailSectionHeader("Where he lives now")
                WhiteCard {
                    VStack(alignment: .leading, spacing: 14) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(verbatim: profile.shelter.name).font(.headline)
                            Text(verbatim: profile.shelter.address)
                                .font(.subheadline)
                                .foregroundStyle(DetailPalette.secondaryText)
                            Text(profile.shelter.hours)
                                .font(.subheadline)
                                .foregroundStyle(DetailPalette.secondaryText)
                        }
                        HStack(spacing: 10) {
                            if let phone = URL(string: "tel:\(profile.shelter.phone.filter(\.isNumber))") {
                                shelterLink("Call", icon: "phone.fill", url: phone)
                            }
                            if let maps = URL(string: "maps://?q=\(profile.shelter.address.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? "")") {
                                shelterLink("Directions", icon: "map.fill", url: maps)
                            }
                        }
                    }
                }
            }
        }
    }

    private func shelterLink(_ title: LocalizedStringKey, icon: String, url: URL) -> some View {
        Link(destination: url) {
            Label(title, systemImage: icon)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.primary)
                .frame(maxWidth: .infinity)
                .frame(height: 44)
                .background(DetailPalette.fill, in: Capsule())
        }
    }
}

// MARK: - Piezas comunes

/// Título de sección fuera de la tarjeta, con un dato opcional a la derecha.
struct DetailSectionHeader: View {
    let title: LocalizedStringKey
    var trailing: Text?

    init(_ title: LocalizedStringKey, trailing: Text? = nil) {
        self.title = title
        self.trailing = trailing
    }

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(title)
                .font(.title3.weight(.semibold))
            Spacer(minLength: 12)
            if let trailing {
                trailing
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(Theme.green)
                    .lineLimit(1)
            }
        }
        .padding(.horizontal, 4)
    }
}

/// Tarjeta blanca con el estilo de la app.
struct WhiteCard<Content: View>: View {
    var padding: CGFloat = 16
    @ViewBuilder var content: Content

    var body: some View {
        content
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(DetailPalette.surface)
            .cardStyle(cornerRadius: 22)
    }
}

/// Dato con etiqueta pequeña arriba.
private struct InfoColumn: View {
    let label: Text
    let value: Text

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            label
                .font(.caption)
                .foregroundStyle(DetailPalette.secondaryText)
            value
                .font(.headline)
                .lineLimit(2)
                .minimumScaleFactor(0.85)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}
