import SwiftUI

enum HomeCoverOption: String, Identifiable {
    case organic, waves, arches, soft, photo

    static let storageKey = "homeCoverDesign"
    static let designs: [Self] = [.organic, .waves, .arches, .soft]
    static let defaultDesign: Self = .organic
    static let defaultAssetName = "home-cover-\(defaultDesign.rawValue)-v1"
    var id: String { rawValue }

    var assetName: String? {
        Self.designs.contains(self) ? "home-cover-\(rawValue)-v1" : nil
    }

    var title: LocalizedStringResource {
        switch self {
        case .organic: "Organic"
        case .waves: "Waves"
        case .arches: "Arches"
        case .soft: "Soft"
        case .photo: "Your photo"
        }
    }

    /// Existing cover photos remain active until a design is explicitly selected.
    static func resolve(savedValue: String, hasPhoto: Bool) -> Self {
        // Migrate the retired Canvas pattern to the first generated design.
        if savedValue == "original" { return defaultDesign }
        guard let saved = Self(rawValue: savedValue) else { return hasPhoto ? .photo : defaultDesign }
        return saved == .photo && !hasPhoto ? defaultDesign : saved
    }
}

struct HomeCoverPicker: View {
    @Environment(\.dismiss) private var dismiss
    let selected: HomeCoverOption
    let onSelect: (HomeCoverOption) -> Void

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text("Choose a background for your Home cover.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 14) {
                        ForEach(HomeCoverOption.designs) { option in
                            Button {
                                onSelect(option)
                                dismiss()
                            } label: {
                                VStack(alignment: .leading, spacing: 0) {
                                    if let asset = option.assetName {
                                        Color.clear
                                            .aspectRatio(2.4, contentMode: .fit)
                                            .overlay { Image(decorative: asset).resizable().scaledToFill() }
                                            .clipped()
                                    }
                                    HStack {
                                        Text(option.title).font(.subheadline.weight(.medium))
                                        Spacer(minLength: 4)
                                        if option == selected {
                                            Image(systemName: "checkmark.circle.fill")
                                                .foregroundStyle(Theme.green)
                                        }
                                    }
                                    .padding(12)
                                    .frame(minHeight: 44)
                                }
                                .foregroundStyle(.primary)
                                .background(Color(.systemBackground))
                                .cardStyle(in: RoundedRectangle(cornerRadius: 18, style: .continuous),
                                           border: option == selected ? Theme.green : Color(.systemGray4).opacity(0.7),
                                           borderWidth: option == selected ? 2 : 1)
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel(Text(option.title))
                            .accessibilityAddTraits(option == selected ? .isSelected : [])
                        }
                    }
                }
                .padding(18)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Cover designs")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } }
            }
        }
        .tint(Theme.green)
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
    }
}

#Preview { HomeCoverPicker(selected: .organic, onSelect: { _ in }) }
