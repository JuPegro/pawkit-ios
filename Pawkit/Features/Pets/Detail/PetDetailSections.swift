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
                    FlowLayout(spacing: 8) {
                        chip(Text(pet.sex.title))
                        chip(pet.age)
                        if profile.isNeutered {
                            chip(Text("Neutered"), checked: true)
                        }
                    }

                    HStack(spacing: 0) {
                        InfoColumn(label: Text("Last weight · \(profile.lastCheckup.dayMonth)"),
                                   value: profile.weightKilograms < 1
                                       ? Text(Measurement(value: profile.weightKilograms * 1_000, unit: UnitMass.grams),
                                              format: .measurement(width: .abbreviated))
                                       : Text(Measurement(value: profile.weightKilograms, unit: UnitMass.kilograms),
                                              format: .measurement(width: .abbreviated)))
                        Rectangle().fill(DetailPalette.hairline).frame(width: 1, height: 36)
                        InfoColumn(label: Text("Conditions on file"), value: condition)
                            .padding(.leading, 16)
                    }
                    .padding(14)
                    .background(DetailPalette.fill, in: RoundedRectangle(cornerRadius: 16, style: .continuous))

                    VStack(spacing: 0) {
                        row("Born", profile.birthDate.shortDay)
                        Divider().overlay(DetailPalette.hairline)
                        row("Size", Text(pet.size.title))
                        Divider().overlay(DetailPalette.hairline)
                        row("Coat", Text(profile.coat))
                        Divider().overlay(DetailPalette.hairline)
                        row("Color", Text(profile.color))
                        Divider().overlay(DetailPalette.hairline)
                        row("At the shelter since", profile.arrivedOn.shortDay)
                    }
                }
            }
        }
    }

    private func chip(_ text: Text, checked: Bool = false) -> some View {
        HStack(spacing: 5) {
            if checked {
                Image(systemName: "checkmark")
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(DetailPalette.positive)
            }
            text.font(.subheadline.weight(.medium))
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 7)
        .background(DetailPalette.fill, in: Capsule())
    }

    private func row(_ label: LocalizedStringKey, _ value: Text) -> some View {
        HStack(alignment: .firstTextBaseline) {
            Text(label)
                .font(.subheadline)
                .foregroundStyle(DetailPalette.secondaryText)
            Spacer(minLength: 16)
            value
                .font(.subheadline.weight(.semibold))
                .multilineTextAlignment(.trailing)
        }
        .padding(.vertical, 12)
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Galería

struct GallerySection: View {
    let profile: AdoptionProfile
    /// Otros videos de la mascota (los de su publicación) que también van en la galería.
    var extraVideos: [String] = []

    @State private var videoOnScreen = false
    @State private var viewerStart: MediaViewer.Start?
    @Environment(\.isTabActive) private var isTabActive
    @Environment(\.scenePhase) private var scenePhase

    /// Miniaturas visibles: como máximo 5 (mínimo 4); el resto se ve en el visor.
    private static let maxTiles = 5

    /// Todas las fotos y videos, en el orden del visor. Las primeras 5 llenan las miniaturas.
    private var media: [GalleryMedia] {
        var items = profile.photos.prefix(3).map(GalleryMedia.photo)
        if let video = profile.playVideo { items.append(.video(video)) }
        items += profile.photos.dropFirst(3).map(GalleryMedia.photo)
        for video in extraVideos where !items.contains(.video(video)) {
            items.append(.video(video))
        }
        return items
    }

    var body: some View {
        let media = media
        let hidden = media.count - Self.maxTiles
        VStack(spacing: 10) {
            if media.count >= 3 {
                HStack(spacing: 10) {
                    tile(media, 0)
                        .frame(height: 320)
                    VStack(spacing: 10) {
                        tile(media, 1)
                        tile(media, 2)
                    }
                    .frame(height: 320)
                }
            }

            if media.count > 3 {
                featured(media[3], in: media)
            }

            if media.count > 4 {
                tile(media, 4, cornerRadius: 28)
                    .frame(height: 230)
                    .overlay {
                        if hidden > 0 {
                            ZStack {
                                Color.black.opacity(0.45)
                                Text(verbatim: "+\(hidden)")
                                    .font(.system(size: 44, weight: .bold, design: .rounded))
                            }
                            .allowsHitTesting(false)
                        }
                    }
                    .overlay(alignment: .bottomLeading) {
                        if hidden <= 0 { caption(profile.lastPhotoCaption) }
                    }
                    .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
                    .accessibilityLabel(hidden > 0 ? Text("\(hidden) more") : Text("Photo"))
            }
        }
        .foregroundStyle(.white)
        .fullScreenCover(item: $viewerStart) { start in
            MediaViewer(media: media, index: start.index)
        }
    }

    /// Pieza grande de la galería: si es video se reproduce; si es foto, se ve fija.
    @ViewBuilder
    private func featured(_ item: GalleryMedia, in media: [GalleryMedia]) -> some View {
        Group {
            switch item {
            case .video(let video):
                LoopingVideoView(resource: video,
                                 isPlaying: videoOnScreen && isTabActive && scenePhase == .active
                                     && viewerStart == nil)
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
            case .photo(let name):
                Color.clear.overlay { Image(name).resizable().scaledToFill().allowsHitTesting(false) }
            }
        }
        .frame(height: 440)
        .frame(maxWidth: .infinity)
        .overlay(alignment: .bottomLeading) {
            caption(profile.playCaption)
        }
        .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
        .tracksOnScreen($videoOnScreen, threshold: 0.4)
        .contentShape(Rectangle())
        .onTapGesture { open(at: 3) }
    }

    /// Miniatura: foto, o la portada de un video con un ícono de reproducir.
    private func tile(_ media: [GalleryMedia], _ index: Int, cornerRadius: CGFloat = 22) -> some View {
        Group {
            switch media[index] {
            case .photo(let name):
                photo(name)
            case .video(let video):
                photo(posterName: video)
                    .overlay {
                        Image(systemName: "play.fill")
                            .font(.title3)
                            .frame(width: 44, height: 44)
                            .background(.black.opacity(0.4), in: Circle())
                    }
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
        .onTapGesture { open(at: index) }
    }

    private func open(at index: Int) {
        viewerStart = MediaViewer.Start(index: index)
    }

    private func photo(posterName video: String) -> some View {
        Color.clear
            .overlay {
                if let poster = UIImage(named: "\(video)-poster.jpg") {
                    Image(uiImage: poster).resizable().scaledToFill().allowsHitTesting(false)
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
            .contentShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
            .accessibilityElement()
            .accessibilityLabel(Text("Video"))
            .accessibilityAddTraits(.isButton)
    }

    private func photo(_ name: String) -> some View {
        Color.clear
            .overlay {
                Image(name)
                    .resizable()
                    .scaledToFill().allowsHitTesting(false)
            }
            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
            .contentShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
            .accessibilityElement()
            .accessibilityLabel(Text("Photo"))
            .accessibilityAddTraits(.isButton)
    }

    private func caption(_ caption: AdoptionProfile.MediaCaption) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(caption.title).font(.headline)
            Text(caption.detail).font(.subheadline).opacity(0.8)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .padding(.top, 30)
        .background(LinearGradient(colors: [.clear, .black.opacity(0.6)], startPoint: .top, endPoint: .bottom))
    }
}

// MARK: - Acordeones

/// Secciones plegables del perfil (de la galería hacia abajo).
enum DetailPanel: Hashable {
    case vaccines, labs, weight, personality, compatibility, adoption
}

// MARK: - Salud

struct HealthSection: View {
    let profile: AdoptionProfile
    @Binding var openPanels: Set<DetailPanel>

    private let columns = [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)]

    private var currentCount: Int {
        profile.vaccines.filter { $0.status == .upToDate }.count
    }

    private var toWatch: Int {
        profile.labTests.filter { !$0.isClear }.count
    }

    var body: some View {
        VStack(spacing: 0) {
            AccordionCard(title: "Vaccinations", isFirst: true, summary: Text("\(currentCount) of \(profile.vaccines.count) current"),
                          panel: .vaccines, openPanels: $openPanels) {
                VStack(spacing: 0) {
                    ForEach(profile.vaccines) { vaccine in
                        vaccineRow(vaccine)
                        if vaccine.id != profile.vaccines.last?.id {
                            Divider().overlay(DetailPalette.hairline)
                        }
                    }
                }
            }

            AccordionCard(title: "Lab results", summary: toWatch == 0
                              ? Text("All clear · \(profile.clinic)")
                              : Text("\(toWatch) to watch · \(profile.clinic)"),
                          panel: .labs, openPanels: $openPanels) {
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

                    Text("Reviewed by \(profile.vet)")
                        .font(.caption)
                        .foregroundStyle(DetailPalette.secondaryText)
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
        .padding(.vertical, 12)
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
    @Binding var openPanels: Set<DetailPanel>

    private var change: Double {
        guard profile.weightHistory.count > 1 else { return 0 }
        let last = profile.weightHistory[profile.weightHistory.count - 1].kilograms
        let previous = profile.weightHistory[profile.weightHistory.count - 2].kilograms
        return last - previous
    }

    /// Escala del gráfico: el historial y el rango saludable, con un poco de margen.
    private var chartDomain: ClosedRange<Double> {
        let values = profile.weightHistory.map(\.kilograms)
            + [profile.healthyWeight.lowerBound, profile.healthyWeight.upperBound]
        let low = values.min() ?? 0, high = values.max() ?? 1
        let pad = max((high - low) * 0.12, high * 0.03)
        return (low - pad)...(high + pad)
    }

    /// Mascotas de menos de 1 kg (aves, roedores) se muestran en gramos.
    private var usesGrams: Bool { profile.weightKilograms < 1 }
    private var unit: String { usesGrams ? "g" : "kg" }

    private func format(_ kilograms: Double, sign: Bool = false) -> String {
        if usesGrams {
            let grams = (kilograms * 1_000).rounded()
            return sign ? grams.formatted(.number.sign(strategy: .always())) : grams.formatted()
        }
        let style = FloatingPointFormatStyle<Double>.number.precision(.fractionLength(1))
        return sign ? kilograms.formatted(style.sign(strategy: .always())) : kilograms.formatted(style)
    }

    private var weight: String { format(profile.weightKilograms) }

    var body: some View {
        AccordionCard(title: "Weight over time", summary: Text("\(weight) \(unit) · within the healthy range"),
                      panel: .weight, openPanels: $openPanels) {
            VStack(alignment: .leading, spacing: 16) {
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text(verbatim: weight)
                        .font(.system(size: 40, weight: .semibold, design: .rounded))
                        .monospacedDigit()
                    Text(verbatim: unit)
                        .font(.subheadline)
                        .foregroundStyle(DetailPalette.secondaryText)
                    Spacer()
                    Text("\(format(change, sign: true)) \(unit) since last month")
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
                .chartYScale(domain: chartDomain)
                .chartXAxis {
                    AxisMarks(values: .stride(by: .month, count: 2)) {
                        AxisValueLabel(format: .dateTime.month(.abbreviated))
                            .foregroundStyle(DetailPalette.secondaryText)
                    }
                }
                .chartYAxis {
                    AxisMarks(position: .leading, values: .automatic(desiredCount: 3)) {
                        AxisGridLine().foregroundStyle(DetailPalette.hairline)
                        AxisValueLabel().foregroundStyle(DetailPalette.secondaryText)
                    }
                }
                .frame(height: 170)

                Text("Healthy \(format(profile.healthyWeight.lowerBound))–\(format(profile.healthyWeight.upperBound)) \(unit)")
                    .font(.caption)
                    .foregroundStyle(DetailPalette.secondaryText)
                    .frame(maxWidth: .infinity)
            }
        }
    }
}

// MARK: - Personalidad

struct PersonalitySection: View {
    let profile: AdoptionProfile
    @Binding var openPanels: Set<DetailPanel>

    private let columns = [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)]

    /// Los rasgos más fuertes, para el resumen.
    private var topTraits: Text {
        let names = profile.traits.filter { $0.level == 5 }.prefix(2).map { Text($0.name) }
        switch names.count {
        case 0: return Text("Calm and balanced")
        case 1: return names[0]
        default: return Text("\(names[0]) · \(names[1])")
        }
    }

    private var friends: Text {
        let names = profile.compatibility.filter { $0.verdict == .yes }.prefix(2).map { Text($0.subject) }
        switch names.count {
        case 0: return Text("Best as an only pet")
        case 1: return names[0]
        default: return Text("\(names[0]) · \(names[1])")
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            AccordionCard(title: "Personality", summary: topTraits,
                          panel: .personality, openPanels: $openPanels) {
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

            AccordionCard(title: "Gets along with", summary: friends,
                          panel: .compatibility, openPanels: $openPanels) {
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
                    .background(color.opacity(0.14), in: Circle())
            }
            Text(item.note)
                .font(.caption)
                .foregroundStyle(DetailPalette.secondaryText)
                .lineLimit(2, reservesSpace: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(DetailPalette.fill, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Adopción

struct AdoptionSection: View {
    let pet: FeedPet
    let profile: AdoptionProfile
    @Binding var openPanels: Set<DetailPanel>

    var body: some View {
        VStack(spacing: 0) {
            AccordionCard(title: "How to adopt \(pet.name)", summary: Text("\(profile.fee.dollars) adoption fee"),
                          panel: .adoption, openPanels: $openPanels) {
                VStack(alignment: .leading, spacing: 16) {
                    VStack(alignment: .leading, spacing: 10) {
                        DetailLabel("The fee includes")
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

                    VStack(alignment: .leading, spacing: 0) {
                        DetailLabel("You'll need")
                            .padding(.bottom, 4)
                        ForEach(Array(profile.requirements.enumerated()), id: \.offset) { index, requirement in
                            HStack(spacing: 12) {
                                Image(systemName: "checkmark.circle")
                                    .foregroundStyle(DetailPalette.gold)
                                Text(requirement).font(.subheadline)
                                Spacer()
                            }
                            .padding(.vertical, 12)
                            if index < profile.requirements.count - 1 {
                                Divider().overlay(DetailPalette.hairline).padding(.leading, 30)
                            }
                        }
                    }
                }
            }
        }
    }
}

/// Refugio donde vive la mascota: tarjeta aparte, siempre visible.
struct ShelterCard: View {
    let petName: String
    let shelter: AdoptionProfile.Shelter

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            DetailSectionHeader("Where \(petName) lives now")
            WhiteCard {
                VStack(alignment: .leading, spacing: 14) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(verbatim: shelter.name).font(.headline)
                        Text(verbatim: shelter.address)
                            .font(.subheadline)
                            .foregroundStyle(DetailPalette.secondaryText)
                        Text(shelter.hours)
                            .font(.subheadline)
                            .foregroundStyle(DetailPalette.secondaryText)
                    }
                    HStack(spacing: 10) {
                        if let phone = URL(string: "tel:\(shelter.phone.filter(\.isNumber))") {
                            shelterLink("Call", icon: "phone.fill", url: phone)
                        }
                        if let maps = URL(string: "maps://?q=\(shelter.address.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? "")") {
                            shelterLink("Directions", icon: "map.fill", url: maps)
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

/// Fila plegable de la lista de acordeones: título y resumen; al tocarla muestra el detalle.
/// Las filas van pegadas dentro de una sola tarjeta (`AccordionGroup`), separadas por una línea.
struct AccordionCard<Content: View>: View {
    let title: LocalizedStringKey
    var isFirst = false
    let summary: Text
    let panel: DetailPanel
    @Binding var openPanels: Set<DetailPanel>
    @ViewBuilder var content: Content

    private var isOpen: Bool { openPanels.contains(panel) }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if !isFirst {
                Divider().overlay(DetailPalette.hairline).padding(.leading, 16)
            }
            Button {
                withAnimation(.snappy(duration: 0.3)) {
                    if isOpen { openPanels.remove(panel) } else { openPanels.insert(panel) }
                }
            } label: {
                HStack(spacing: 12) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(title)
                            .font(.headline)
                        summary
                            .font(.subheadline)
                            .foregroundStyle(DetailPalette.secondaryText)
                            .lineLimit(1)
                    }
                    Spacer(minLength: 8)
                    Image(systemName: "chevron.down")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(DetailPalette.secondaryText)
                        .rotationEffect(.degrees(isOpen ? 180 : 0))
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 14)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityAddTraits(isOpen ? [.isButton, .isSelected] : .isButton)
            .sensoryFeedback(.selection, trigger: isOpen)

            if isOpen {
                content
                    .padding(.horizontal, 16)
                    .padding(.bottom, 16)
                    .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// Tarjeta blanca que agrupa las filas de acordeón.
struct AccordionGroup<Content: View>: View {
    @ViewBuilder var content: Content

    var body: some View {
        VStack(spacing: 0) { content }
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(DetailPalette.surface)
            .cardStyle(cornerRadius: 22)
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
