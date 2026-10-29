import Charts
import SwiftUI

private extension Date {
    var shortDay: Text {
        Text(self, format: .dateTime.day().month(.abbreviated).year())
    }
}

private extension Decimal {
    var doubleValue: Double { (self as NSDecimalNumber).doubleValue }
}

// MARK: - Datos básicos

struct OverviewSection: View {
    let pet: FeedPet
    let profile: AdoptionProfile

    private let columns = [GridItem(.flexible(), alignment: .topLeading),
                           GridItem(.flexible(), alignment: .topLeading),
                           GridItem(.flexible(), alignment: .topLeading)]

    var body: some View {
        DetailCard(title: "At a glance", tint: DetailPalette.olive) {
            LazyVGrid(columns: columns, alignment: .leading, spacing: 18) {
                stat("Age", Text("\(pet.ageInYears) years"))
                stat("Weight", Text(Measurement(value: profile.weightKilograms, unit: UnitMass.kilograms),
                                    format: .measurement(width: .abbreviated)))
                stat("Sex", Text(pet.sex.title))
                stat("Size", Text(pet.size.title))
                stat("Coat", Text(profile.coat))
                stat("Color", Text(profile.color))
            }

            Divider().overlay(DetailPalette.hairline)

            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    DetailLabel("Born")
                    profile.birthDate.shortDay.font(.subheadline.weight(.semibold))
                }
                Spacer()
                VStack(alignment: .leading, spacing: 4) {
                    DetailLabel("At the shelter since")
                    profile.arrivedOn.shortDay.font(.subheadline.weight(.semibold))
                }
            }
        }
    }

    private func stat(_ label: LocalizedStringKey, _ value: Text) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            DetailLabel(label)
            value
                .font(.headline)
                .lineLimit(2)
                .minimumScaleFactor(0.8)
        }
        .accessibilityElement(children: .combine)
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
        DetailCard(title: "Medical record",
                   subtitle: Text("Last check-up \(profile.lastCheckup.shortDay) · \(profile.vet), \(profile.clinic)"),
                   tint: DetailPalette.pine) {
            VStack(alignment: .leading, spacing: 12) {
                DetailLabel("Vaccines")
                ForEach(profile.vaccines) { vaccine in
                    HStack(alignment: .firstTextBaseline) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(vaccine.name).font(.subheadline.weight(.semibold))
                            Text("Applied \(vaccine.appliedOn.shortDay)")
                                .font(.caption)
                                .foregroundStyle(DetailPalette.secondaryText)
                        }
                        Spacer()
                        status(of: vaccine)
                    }
                    if vaccine.id != profile.vaccines.last?.id {
                        Divider().overlay(DetailPalette.fill)
                    }
                }
            }

            VStack(alignment: .leading, spacing: 12) {
                DetailLabel("Lab tests")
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
            }

            FlowLayout(spacing: 8) {
                if profile.isNeutered { flag("Neutered") }
                if let microchip = profile.microchip {
                    flag(Text("Microchip \(microchip)"))
                }
                flag(Text("Dewormed \(Text(profile.dewormedOn, format: .dateTime.day().month(.abbreviated)))"))
            }
        }
    }

    @ViewBuilder
    private func status(of vaccine: AdoptionProfile.Vaccine) -> some View {
        switch vaccine.status {
        case .upToDate:
            badge(Text("Up to date"), color: DetailPalette.positive)
        case .dueSoon:
            badge(Text("Due \(Text(vaccine.nextDue, format: .dateTime.day().month(.abbreviated)))"),
                  color: DetailPalette.warning)
        case .overdue:
            badge(Text("Overdue"), color: DetailPalette.negative)
        }
    }

    private func badge(_ text: Text, color: Color) -> some View {
        text
            .font(.caption.weight(.semibold))
            .foregroundStyle(color)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(color.opacity(0.14), in: Capsule())
    }

    private func flag(_ title: LocalizedStringKey) -> some View {
        flag(Text(title))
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

    var body: some View {
        DetailCard(title: "Weight", subtitle: Text("Within the healthy range for his size")) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(Measurement(value: profile.weightKilograms, unit: UnitMass.kilograms),
                     format: .measurement(width: .abbreviated))
                    .font(.system(size: 40, weight: .bold, design: .rounded))
                    .monospacedDigit()
                Text("\(change.formatted(.number.precision(.fractionLength(1)).sign(strategy: .always()))) kg since last month")
                    .font(.subheadline)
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
                    .foregroundStyle(DetailPalette.positive.opacity(0.12))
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
                    AxisGridLine().foregroundStyle(DetailPalette.fill)
                    AxisValueLabel().foregroundStyle(DetailPalette.secondaryText)
                }
            }
            .frame(height: 180)

            HStack(spacing: 6) {
                RoundedRectangle(cornerRadius: 2)
                    .fill(DetailPalette.positive.opacity(0.35))
                    .frame(width: 14, height: 8)
                Text("Healthy range \(profile.healthyWeight.lowerBound.formatted())–\(profile.healthyWeight.upperBound.formatted()) kg")
                    .font(.caption)
                    .foregroundStyle(DetailPalette.secondaryText)
            }
        }
    }
}

// MARK: - Personalidad

struct PersonalitySection: View {
    let profile: AdoptionProfile

    private let columns = [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)]

    var body: some View {
        DetailCard(title: "Personality", tint: DetailPalette.bark) {
            VStack(spacing: 12) {
                ForEach(profile.traits) { trait in
                    HStack {
                        Text(trait.name)
                            .font(.subheadline.weight(.medium))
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

            VStack(alignment: .leading, spacing: 10) {
                DetailLabel("Gets along with")
                LazyVGrid(columns: columns, spacing: 10) {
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
        return VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(item.subject).font(.subheadline.weight(.semibold))
                Spacer()
                Image(systemName: symbol)
                    .font(.caption.weight(.bold))
                    .foregroundStyle(color)
                    .frame(width: 22, height: 22)
                    .background(color.opacity(0.16), in: Circle())
            }
            Text(item.note)
                .font(.caption)
                .foregroundStyle(DetailPalette.secondaryText)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, minHeight: 72, alignment: .topLeading)
        .padding(12)
        .background(DetailPalette.fill, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Cuidados y costos

struct CareSection: View {
    let profile: AdoptionProfile

    var body: some View {
        DetailCard(title: "Care & costs", subtitle: Text("What a normal month with him looks like")) {
            VStack(spacing: 14) {
                ForEach(profile.care) { need in
                    HStack(spacing: 14) {
                        IconlyImage(need.icon, style: .bold, size: 20)
                            .foregroundStyle(DetailPalette.gold)
                            .frame(width: 40, height: 40)
                            .background(DetailPalette.gold.opacity(0.12), in: Circle())
                        VStack(alignment: .leading, spacing: 2) {
                            Text(need.title).font(.subheadline.weight(.semibold))
                            Text(need.detail)
                                .font(.caption)
                                .foregroundStyle(DetailPalette.secondaryText)
                        }
                        Spacer(minLength: 0)
                    }
                    .accessibilityElement(children: .combine)
                }
            }

            Divider().overlay(DetailPalette.hairline)

            HStack(alignment: .center, spacing: 20) {
                Chart(profile.monthlyCosts) { cost in
                    SectorMark(angle: .value("Amount", cost.amount.doubleValue),
                               innerRadius: .ratio(0.64),
                               angularInset: 2)
                        .cornerRadius(4)
                        .foregroundStyle(cost.color)
                }
                .chartLegend(.hidden)
                .frame(width: 136, height: 136)
                .overlay {
                    VStack(spacing: 0) {
                        Text(verbatim: profile.monthlyTotal.pesos)
                            .font(.headline)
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

// MARK: - Adopción

struct AdoptionSection: View {
    let pet: FeedPet
    let profile: AdoptionProfile
    @Binding var applicationStarted: Bool

    var body: some View {
        VStack(spacing: 14) {
            DetailCard(title: "How to adopt \(pet.name)", tint: DetailPalette.olive) {
                HStack(alignment: .firstTextBaseline) {
                    VStack(alignment: .leading, spacing: 2) {
                        DetailLabel("Adoption fee")
                        Text(verbatim: profile.fee.pesos)
                            .font(.system(size: 34, weight: .bold, design: .rounded))
                            .monospacedDigit()
                    }
                    Spacer()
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

                Divider().overlay(DetailPalette.hairline)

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

                Divider().overlay(DetailPalette.hairline)

                VStack(alignment: .leading, spacing: 10) {
                    DetailLabel("You'll need")
                    ForEach(Array(profile.requirements.enumerated()), id: \.offset) { _, requirement in
                        HStack(alignment: .firstTextBaseline, spacing: 10) {
                            Circle().fill(DetailPalette.gold).frame(width: 5, height: 5)
                            Text(requirement).font(.subheadline)
                        }
                    }
                }

                StartAdoptionButton(isStarted: $applicationStarted, fullWidth: true)
                    .padding(.top, 4)
            }

            DetailCard(title: "Where he lives now") {
                VStack(alignment: .leading, spacing: 6) {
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

    private func shelterLink(_ title: LocalizedStringKey, icon: String, url: URL) -> some View {
        Link(destination: url) {
            Label(title, systemImage: icon)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.primary)
                .frame(maxWidth: .infinity)
                .frame(height: 44)
                .background(DetailPalette.fill, in: Capsule())
                .overlay(Capsule().strokeBorder(DetailPalette.hairline))
        }
    }
}
