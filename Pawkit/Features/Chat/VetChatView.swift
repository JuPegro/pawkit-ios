import AVKit
import PDFKit
import PhotosUI
import QuickLook
import SwiftUI

/// Lo que puede llevar una publicación del hilo.
enum ChatContent: Equatable {
    case photo(Data)
    case video(PetMedia)
    case document(url: URL, name: String, size: Int64)
    case audio(url: URL, duration: TimeInterval)
    case diagnosis(Diagnosis)
}

/// Diagnóstico que envía el veterinario: qué tiene, qué encontró, el plan y los medicamentos.
struct Diagnosis: Equatable {
    struct Medication: Equatable {
        let name: String
        let dose: String
    }

    let title: String
    let findings: [String]
    let plan: String
    let medications: [Medication]
    var followUp: Date?
}

/// Publicación del hilo de una cita: un avance del veterinario o algo que subió el dueño.
struct ChatUpdate: Identifiable, Equatable {
    let id = UUID()
    /// nil = el dueño (tú).
    let author: String?
    var text: String?
    var attachment: ChatContent?
    let date: Date
    /// Reacción del dueño (emoji), como en WhatsApp.
    var reaction: String?
    var seen = true
    /// Mensaje de estado de la veterinaria: la mascota pasó a esta etapa.
    var stage: CareStage?
    /// Confirmación de la cita que envía la clínica.
    var confirmation: VisitConfirmation?
}

/// Cita confirmada por la clínica: dónde, para quién y cuándo.
struct VisitConfirmation: Equatable {
    let clinic: String
    let address: String
    let distance: String
    let visit: String
    let date: Date
}

/// Etapas de la mascota en la clínica durante la cita.
enum CareStage: Int, CaseIterable {
    case checkedIn, exam, treatment, recovery, ready

    var title: LocalizedStringResource {
        switch self {
        case .checkedIn: "Checked in"
        case .exam: "Exam"
        case .treatment: "Treatment"
        case .recovery: "Recovery"
        case .ready: "Ready"
        }
    }

    /// Frase del aviso de estado, con la etapa resaltada.
    func message(for pet: String) -> Text {
        let name = Text(verbatim: pet)
        return switch self {
        case .checkedIn: Text("\(name) \(Text("checked in").fontWeight(.semibold))")
        case .exam: Text("\(name) is \(Text("being examined").fontWeight(.semibold))")
        case .treatment: Text("\(name) is \(Text("in treatment").fontWeight(.semibold))")
        case .recovery: Text("\(name) is \(Text("recovering").fontWeight(.semibold))")
        case .ready: Text("\(name) is \(Text("ready for pickup").fontWeight(.semibold))")
        }
    }
}

/// Hilo de una cita, como Gemma Vet: el veterinario publica avances de la mascota (foto, video,
/// documento o nota de voz con texto) y mensajes de estado ("pasó a Recuperación"); el dueño
/// reacciona, responde y sube lo suyo. Los avances son de ejemplo hasta tener servidor.
struct VetChatView: View {
    let vet: String
    let petName: String

    @Environment(PetStore.self) private var store
    /// El hilo es grupal: veterinarios, el dueño y sus co-dueños.
    @AppStorage(CoOwnerList.key) private var coOwnerList = CoOwnerList()
    @State private var showsMembers = false
    @State private var isSearching = false
    @State private var query = ""
    @State private var showsGallery = false
    @FocusState private var searchFocused: Bool
    @State private var updates: [ChatUpdate] = []
    @State private var draft = ""
    /// Publicación con la barra de reacciones abierta.
    @State private var reacting: ChatUpdate.ID?

    private static let reactions = ["❤️", "👍", "😂", "😮", "😢", "🙏"]

    @State private var photoItems: [PhotosPickerItem] = []
    @State private var picksMedia = false
    @State private var importsDocument = false
    @State private var recorder = VoiceRecorder()
    @State private var player = VoicePlayer()
    @State private var playingVideo: PetMedia?
    @State private var previewDocument: URL?

    private var pet: Pet? { store.pets.first { $0.name == petName } }
    private var trimmedDraft: String { draft.trimmingCharacters(in: .whitespacesAndNewlines) }

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(spacing: 14) {
                    if isSearching, !trimmedQuery.isEmpty {
                        Text("\(visibleUpdates.count) results")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.secondary)
                            .frame(maxWidth: .infinity)
                    }
                    ForEach(visibleUpdates) { update in
                        Group {
                            if let confirmation = update.confirmation {
                                confirmationCard(confirmation, sent: update.date)
                            } else if let stage = update.stage {
                                statusMessage(stage, date: update.date)
                            } else {
                                card(update)
                            }
                        }
                        .id(update.id)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
            }
            .scrollIndicators(.hidden)
            .scrollDismissesKeyboard(.interactively)
            .simultaneousGesture(TapGesture().onEnded {
                if reacting != nil { withAnimation(.snappy) { reacting = nil } }
            })
            .onChange(of: updates.count) {
                withAnimation(.snappy) { proxy.scrollTo(updates.last?.id, anchor: .bottom) }
            }
        }
        .background(Color(.systemGroupedBackground))
        .safeAreaInset(edge: .top, spacing: 0) {
            if isSearching {
                searchBar.transition(.move(edge: .top).combined(with: .opacity))
            } else if showsMembers {
                membersStrip.transition(.move(edge: .top).combined(with: .opacity))
            }
        }
        .animation(.snappy, value: showsMembers)
        .animation(.snappy, value: isSearching)
        .navigationDestination(isPresented: $showsGallery) {
            ChatGalleryView(updates: updates, player: player,
                            onOpenVideo: { playingVideo = $0 }, onOpenDocument: { previewDocument = $0 })
        }
        .safeAreaInset(edge: .bottom, spacing: 0) { composer }
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.visible, for: .navigationBar)
        .toolbar {
            ToolbarItem(placement: .principal) {
                VStack(spacing: 1) {
                    Text(verbatim: petName)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.primary)
                    Button { showsMembers.toggle() } label: {
                        HStack(spacing: 3) {
                            Text("\(vet) · \(members.count) members")
                            Image(systemName: "chevron.down")
                                .font(.system(size: 8, weight: .bold))
                                .rotationEffect(.degrees(showsMembers ? 180 : 0))
                        }
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    }
                    .buttonStyle(.plain)
                }
            }
            ToolbarItem(placement: .topBarTrailing) {
                authorAvatar(vet, size: 36)
            }
        }
        .onAppear(perform: loadDemo)
        .photosPicker(isPresented: $picksMedia, selection: $photoItems, maxSelectionCount: 5,
                      matching: .any(of: [.images, .videos]))
        .onChange(of: photoItems) { sendLibraryItems() }
        .fileImporter(isPresented: $importsDocument, allowedContentTypes: ChatFiles.documentTypes) { result in
            if case .success(let url) = result, let doc = ChatFiles.importDocument(url) {
                post(attachment: .document(url: doc.url, name: doc.name, size: doc.size))
            }
        }
        .quickLookPreview($previewDocument)
        .fullScreenCover(item: $playingVideo) { media in
            if let url = media.videoURL {
                VideoPlayer(player: AVPlayer(url: url))
                    .ignoresSafeArea()
                    .overlay(alignment: .topTrailing) {
                        Button { playingVideo = nil } label: {
                            Image(systemName: "xmark")
                                .font(.headline)
                                .foregroundStyle(.white)
                                .frame(width: 44, height: 44)
                                .glassBackground(in: Circle())
                        }
                        .padding()
                        .accessibilityLabel(Text("Close"))
                    }
            }
        }
    }

    // MARK: - Publicaciones

    /// Confirmación de la cita, como la de la referencia: clínica, dirección, mensaje y fecha.
    private func confirmationCard(_ confirmation: VisitConfirmation, sent: Date) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                Image(systemName: "cross.case.fill")
                    .font(.system(size: 18))
                    .foregroundStyle(.white)
                    .frame(width: 42, height: 42)
                    .background(LinearGradient(colors: [Theme.green, Theme.greenDark],
                                               startPoint: .topLeading, endPoint: .bottomTrailing), in: Circle())
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 1) {
                    Text(verbatim: confirmation.clinic)
                        .font(.subheadline.weight(.semibold))
                    Text(verbatim: "\(confirmation.address) · \(confirmation.distance)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            Text("Your \(Text(verbatim: confirmation.visit)) for \(Text(verbatim: petName)) is confirmed.")
                .font(.subheadline)
                .fixedSize(horizontal: false, vertical: true)
            HStack(alignment: .firstTextBaseline) {
                Text(confirmation.date, format: .dateTime.weekday(.wide).month(.wide).day().hour().minute())
                    .font(.footnote.weight(.semibold))
                Spacer(minLength: 8)
                Text(sent, format: .dateTime.hour().minute())
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.greenLight.opacity(0.75), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .accessibilityElement(children: .combine)
    }

    /// Aviso de la veterinaria cuando la mascota cambia de etapa, centrado y discreto.
    private func statusMessage(_ stage: CareStage, date: Date) -> some View {
        HStack(spacing: 6) {
            Circle().fill(Theme.green).frame(width: 7, height: 7)
            stage.message(for: petName)
                .foregroundStyle(Theme.greenDark)
            Text(verbatim: "·").foregroundStyle(.tertiary)
            Text(date, format: .relative(presentation: .named))
                .foregroundStyle(.secondary)
        }
        .font(.caption)
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
        .background(Theme.greenLight.opacity(0.7), in: Capsule())
        .frame(maxWidth: .infinity)
        .padding(.vertical, 2)
    }

    /// La veterinaria a la izquierda (tarjeta blanca con su avatar y nombre); el dueño a la
    /// derecha (burbuja verde). Así se distingue quién publicó cada cosa.
    private func card(_ update: ChatUpdate) -> some View {
        let mine = update.author == nil
        let shape = RoundedRectangle(cornerRadius: 20, style: .continuous)
        return HStack(alignment: .bottom, spacing: 8) {
            if mine {
                Spacer(minLength: 48)
            } else {
                authorAvatar(update.author ?? "")
            }
            // La hora va a la derecha sin estirar la burbuja: la burbuja mide lo que su contenido.
            VStack(alignment: .trailing, spacing: 0) {
                VStack(alignment: .leading, spacing: 0) {
                    if let author = update.author {
                        HStack(spacing: 6) {
                            Text(verbatim: author)
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(color(of: author))
                            if isVet(author) {
                                Text("Vet")
                                    .font(.system(size: 9, weight: .bold))
                                    .textCase(.uppercase)
                                    .foregroundStyle(Theme.greenDark)
                                    .padding(.horizontal, 5)
                                    .padding(.vertical, 1.5)
                                    .background(Theme.greenLight, in: Capsule())
                            }
                        }
                        .padding(.horizontal, 14)
                            .padding(.top, 10)
                            .padding(.bottom, update.attachment == nil ? 2 : 10)
                    }
                    if let attachment = update.attachment {
                        attachmentView(attachment)
                            .padding(.top, mine ? 4 : 0)
                    }
                    if let text = update.text {
                        highlighted(text)
                            .font(.subheadline)
                            .fixedSize(horizontal: false, vertical: true)
                            .padding(.horizontal, 14)
                            .padding(.top, update.attachment == nil && mine ? 10 : 8)
                    }
                }
                HStack(spacing: 4) {
                    Text(update.date, format: .dateTime.hour().minute())
                        .font(.caption2)
                    if mine {
                        Image(systemName: "checkmark")
                            .overlay(Image(systemName: "checkmark").offset(x: 4))
                            .font(.system(size: 9, weight: .bold))
                            .padding(.trailing, 4)
                            .accessibilityLabel(Text(update.seen ? "Seen" : "Sent"))
                    }
                }
                .opacity(0.6)
                .padding(.leading, 14)
                .padding(.trailing, mine ? 12 : 14)
                .padding(.top, 4)
                .padding(.bottom, 9)
            }
            .foregroundStyle(mine ? Color.white : .primary)
            .background(mine ? AnyShapeStyle(Theme.green) : AnyShapeStyle(Color(.systemBackground)), in: shape)
            .clipShape(shape)
            .cardStyle(in: shape, border: mine ? .clear : Color(.systemGray4).opacity(0.7))
            .contentShape(shape)
            // Como WhatsApp: doble toque = ❤️, mantener presionado = elegir reacción.
            .onTapGesture(count: 2) { react(update, with: "❤️") }
            .onLongPressGesture(minimumDuration: 0.35) {
                withAnimation(.spring(duration: 0.3, bounce: 0.3)) { reacting = update.id }
            }
            .sensoryFeedback(.impact(weight: .light), trigger: reacting == update.id)
            .overlay(alignment: mine ? .bottomLeading : .bottomTrailing) {
                if let reaction = update.reaction {
                    Button { withAnimation(.spring(duration: 0.3, bounce: 0.3)) { reacting = update.id } } label: {
                        Text(verbatim: reaction)
                            .font(.system(size: 15))
                            .padding(.horizontal, 7)
                            .padding(.vertical, 3)
                            .background(Color(.systemBackground), in: Capsule())
                            .cardStyle(in: Capsule())
                    }
                    .buttonStyle(.plain)
                    .offset(x: mine ? 14 : -14, y: 12)
                    .transition(.scale.combined(with: .opacity))
                    .accessibilityLabel(Text("Reaction \(reaction)"))
                }
            }
            .overlay(alignment: mine ? .topTrailing : .topLeading) {
                if reacting == update.id { reactionBar(for: update).offset(y: -50) }
            }
            // Después del fondo: la burbuja abraza su contenido y solo se limita el ancho máximo.
            .frame(maxWidth: 290, alignment: mine ? .trailing : .leading)
            if !mine { Spacer(minLength: 24) }
        }
        .zIndex(reacting == update.id ? 1 : 0)
        .padding(.bottom, update.reaction == nil ? 0 : 10)
        .transition(.move(edge: .bottom).combined(with: .opacity))
    }

    /// Foto del veterinario si hay (de muestra, local), o sus iniciales; co-dueños con su color.
    private func authorAvatar(_ name: String, size: CGFloat = 30) -> some View {
        Group {
            if let photo = Self.vetPhotos[name].flatMap({ UIImage(named: $0) }) {
                Image(uiImage: photo).resizable().scaledToFill()
            } else {
                Text(verbatim: UserProfile.initials(from: name.replacingOccurrences(of: "Dr. ", with: "")))
                    .font(.system(size: size * 0.36, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(isVet(name)
                                ? AnyShapeStyle(LinearGradient(colors: [Theme.green, Theme.greenDark],
                                                               startPoint: .topLeading, endPoint: .bottomTrailing))
                                : AnyShapeStyle(color(of: name).gradient))
            }
        }
        .frame(width: size, height: size)
        .clipShape(Circle())
        .accessibilityHidden(true)
    }

    /// Fotos de los veterinarios de ejemplo (assets locales, sin subir al repo).
    private static let vetPhotos = ["Dr. Ana Reyes": "service-checkup"]

    // MARK: - Integrantes

    /// Co-dueños en el grupo (como mucho 3 en el ejemplo).
    private var coOwners: [CoOwner] { Array(coOwnerList.items.prefix(3)) }

    private var vets: [String] { [vet, "Dr. Luis Mejía"] }

    /// Veterinarios, tú y los co-dueños.
    private var members: [String] { vets + [String(localized: "You")] + coOwners.map(\.name) }

    private func isVet(_ name: String) -> Bool { name.hasPrefix("Dr.") }

    /// Veterinarios en verde oscuro; cada co-dueño con su color.
    private func color(of name: String) -> Color {
        coOwners.first { $0.name == name }?.color ?? Theme.greenDark
    }

    private var membersStrip: some View {
        ScrollView(.horizontal) {
            HStack(spacing: 14) {
                ForEach(members, id: \.self) { name in
                    VStack(spacing: 4) {
                        if name == String(localized: "You") {
                            UserAvatar(size: 40)
                        } else {
                            authorAvatar(name, size: 40)
                        }
                        Text(verbatim: name.replacingOccurrences(of: "Dr. ", with: ""))
                            .font(.caption2.weight(.medium))
                            .lineLimit(1)
                        Text(isVet(name) ? "Vet" : (name == String(localized: "You") ? "Owner" : "Co-owner"))
                            .font(.system(size: 9))
                            .foregroundStyle(.secondary)
                    }
                    .frame(width: 64)
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
        }
        .scrollIndicators(.hidden)
        .safeAreaInset(edge: .bottom, spacing: 0) {
            HStack(spacing: 10) {
                stripAction("Search", symbol: "magnifyingglass") {
                    showsMembers = false
                    isSearching = true
                    searchFocused = true
                }
                stripAction("Media, docs & audio", symbol: "photo.on.rectangle.angled", count: mediaCount) {
                    showsGallery = true
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 10)
        }
        .background(Color(.systemBackground))
        .overlay(alignment: .bottom) { Divider() }
    }

    private func stripAction(_ title: LocalizedStringKey, symbol: String, count: Int? = nil,
                             action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Image(systemName: symbol).font(.footnote.weight(.semibold))
                Text(title).font(.footnote.weight(.semibold))
                if let count {
                    Text(count, format: .number)
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(.secondary)
                }
            }
            .foregroundStyle(Theme.greenDark)
            .frame(maxWidth: .infinity, minHeight: 36)
            .background(Theme.greenLight.opacity(0.7), in: Capsule())
        }
        .buttonStyle(.plain)
    }

    // MARK: - Buscar

    private var trimmedQuery: String { query.trimmingCharacters(in: .whitespaces) }

    /// Con búsqueda, solo las publicaciones cuyo texto coincide (sin avisos de estado).
    private var visibleUpdates: [ChatUpdate] {
        guard isSearching, !trimmedQuery.isEmpty else { return updates }
        return updates.filter { $0.stage == nil && ($0.text?.localizedCaseInsensitiveContains(trimmedQuery) ?? false) }
    }

    private var mediaCount: Int { updates.filter { $0.attachment != nil }.count }

    private var searchBar: some View {
        HStack(spacing: 10) {
            HStack(spacing: 8) {
                IconlyImage(.search, size: 16).foregroundStyle(.secondary)
                TextField("Search messages", text: $query)
                    .font(.subheadline)
                    .focused($searchFocused)
                    .submitLabel(.search)
            }
            .padding(.horizontal, 14)
            .frame(height: 40)
            .background(Color(.systemBackground), in: Capsule())
            .cardStyle(in: Capsule())
            Button("Cancel") {
                query = ""
                isSearching = false
            }
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(Theme.greenDark)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .background(Color(.systemGroupedBackground))
    }

    /// El texto con lo buscado resaltado en verde.
    private func highlighted(_ text: String) -> Text {
        guard isSearching, !trimmedQuery.isEmpty else { return Text(verbatim: text) }
        var attributed = AttributedString(text)
        var searchStart = attributed.startIndex
        while let range = attributed[searchStart...].range(of: trimmedQuery, options: [.caseInsensitive, .diacriticInsensitive]) {
            attributed[range].backgroundColor = Theme.greenLight
            attributed[range].foregroundColor = Theme.greenDark
            searchStart = range.upperBound
        }
        return Text(attributed)
    }

    /// Barra de emojis sobre la publicación; tocar el mismo otra vez lo quita.
    private func reactionBar(for update: ChatUpdate) -> some View {
        HStack(spacing: 4) {
            ForEach(Self.reactions, id: \.self) { emoji in
                Button { react(update, with: emoji) } label: {
                    Text(verbatim: emoji)
                        .font(.system(size: 26))
                        .frame(width: 40, height: 40)
                        .background(update.reaction == emoji ? Theme.greenLight : .clear, in: Circle())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 6)
        .padding(.vertical, 4)
        .background(Color(.systemBackground), in: Capsule())
        .cardStyle(in: Capsule())
        .transition(.scale(scale: 0.6, anchor: .bottomLeading).combined(with: .opacity))
    }

    private func react(_ update: ChatUpdate, with emoji: String) {
        guard let index = updates.firstIndex(where: { $0.id == update.id }) else { return }
        withAnimation(.spring(duration: 0.3, bounce: 0.35)) {
            updates[index].reaction = updates[index].reaction == emoji ? nil : emoji
            reacting = nil
        }
    }

    @ViewBuilder private func attachmentView(_ attachment: ChatContent) -> some View {
        switch attachment {
        case .photo(let data):
            if let image = UIImage(data: data) {
                Color.clear
                    .frame(width: 290, height: 220)
                    .overlay { Image(uiImage: image).resizable().scaledToFill().allowsHitTesting(false) }
                    .clipped()
            }
        case .video(let media):
            Button { playingVideo = media } label: {
                Color.clear
                    .frame(width: 290, height: 220)
                    .overlay {
                        if let image = UIImage(data: media.image) {
                            Image(uiImage: image).resizable().scaledToFill()
                        }
                    }
                    .overlay {
                        Image(systemName: "play.fill")
                            .font(.title3)
                            .foregroundStyle(.white)
                            .frame(width: 50, height: 50)
                            .background(.black.opacity(0.4), in: Circle())
                    }
                    .clipped()
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Text("Video"))
        case .document(let url, let name, let size):
            DocumentPreview(url: url, name: name, size: size) { previewDocument = url }
                .padding(.horizontal, 10)
        case .audio(let url, let duration):
            VoiceNoteView(url: url, duration: duration, player: player)
                .padding(.horizontal, 14)
                .padding(.top, 2)
        case .diagnosis(let diagnosis):
            DiagnosisView(diagnosis: diagnosis)
                .padding(.horizontal, 14)
        }
    }

    // MARK: - Escribir

    private var composer: some View {
        HStack(spacing: 10) {
            Menu {
                Button("Photo or video", systemImage: "photo.on.rectangle") { picksMedia = true }
                Button("Document", systemImage: "doc") { importsDocument = true }
            } label: {
                Image(systemName: "plus")
                    .font(.headline)
                    .foregroundStyle(.primary)
                    .frame(width: 46, height: 46)
                    .background(Color(.systemBackground), in: Circle())
                    .cardStyle(in: Circle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Text("Attach"))

            Group {
                if recorder.isRecording, let start = recorder.startedAt {
                    HStack(spacing: 8) {
                        Circle().fill(.red).frame(width: 8, height: 8)
                        TimelineView(.periodic(from: .now, by: 1)) { context in
                            Text(Duration.seconds(context.date.timeIntervalSince(start)),
                                 format: .time(pattern: .minuteSecond))
                                .font(.subheadline.monospacedDigit())
                        }
                        Spacer()
                        Button("Cancel") { recorder.cancel() }
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.secondary)
                    }
                    .padding(.horizontal, 16)
                    .frame(minHeight: 46)
                } else {
                    TextField("Write to \(vet)", text: $draft, axis: .vertical)
                        .font(.subheadline)
                        .lineLimit(1...4)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 13)
                }
            }
            .background(Color(.systemBackground), in: RoundedRectangle(cornerRadius: 23, style: .continuous))
            .cardStyle(in: RoundedRectangle(cornerRadius: 23, style: .continuous))

            // Sin texto, el botón graba una nota de voz.
            Button(action: primaryAction) {
                Group {
                    if trimmedDraft.isEmpty {
                        Image(systemName: recorder.isRecording ? "stop.fill" : "mic.fill").font(.headline)
                    } else {
                        IconlyImage(.send, style: .bold, size: 20)
                    }
                }
                .foregroundStyle(.white)
                .frame(width: 46, height: 46)
                .background(recorder.isRecording ? Color.red : Theme.green, in: Circle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Text(trimmedDraft.isEmpty ? (recorder.isRecording ? "Stop recording" : "Record voice note") : "Send"))
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .background(Color(.systemGroupedBackground).opacity(0.96))
    }

    private func primaryAction() {
        if !trimmedDraft.isEmpty {
            post(text: trimmedDraft)
            draft = ""
        } else if recorder.isRecording {
            if let note = recorder.stop() { post(attachment: .audio(url: note.url, duration: note.duration)) }
        } else {
            Task { _ = await recorder.start() }
        }
    }

    private func post(text: String? = nil, attachment: ChatContent? = nil) {
        withAnimation(.snappy) {
            updates.append(ChatUpdate(author: nil, text: text, attachment: attachment, date: .now, seen: false))
        }
    }

    private func sendLibraryItems() {
        let items = photoItems
        guard !items.isEmpty else { return }
        photoItems = []
        Task {
            for item in items {
                if item.supportedContentTypes.contains(where: { $0.conforms(to: .movie) }) {
                    if let movie = try? await item.loadTransferable(type: PickedMovie.self),
                       let video = await PetMedia.video(from: movie.url) {
                        post(attachment: .video(video))
                    }
                } else if let data = try? await item.loadTransferable(type: Data.self),
                          let jpeg = UIImage(data: data)?.downscaledJPEG(maxSide: 900) {
                    post(attachment: .photo(jpeg))
                }
            }
        }
    }

    // MARK: - Ejemplo

    /// Avances de ejemplo: estados, foto, video, nota de voz, informe PDF, diagnóstico y algún
    /// mensaje del dueño, para ver todos los tipos en el hilo.
    private func loadDemo() {
        guard updates.isEmpty else { return }
        let now = Date.now
        func ago(_ minutes: Double) -> Date { now.addingTimeInterval(-minutes * 60) }
        let report = ChatSamples.labReport(for: petName)
        var items = [
            ChatUpdate(author: vet, date: ago(60 * 26), confirmation: VisitConfirmation(
                clinic: "Pawkit Animal Hospital", address: "Av. Winston Churchill 95", distance: "1.2 km",
                visit: String(localized: "annual check-up"), date: ago(195))),
            ChatUpdate(author: vet, date: ago(190), stage: .checkedIn),
            ChatUpdate(author: vet,
                       text: String(localized: "\(petName) checked in and is calm. We'll start the exam shortly."),
                       date: ago(188)),
            ChatUpdate(author: nil, text: String(localized: "Thank you! He hasn't eaten much since yesterday."),
                       date: ago(185)),
            ChatUpdate(author: vet, date: ago(150), stage: .exam),
            ChatUpdate(author: "Dr. Luis Mejía",
                       text: String(localized: "Blood test results are in. Everything looks within the normal range."),
                       attachment: report.map { .document(url: $0.url, name: $0.name, size: $0.size) },
                       date: ago(120)),
            ChatUpdate(author: vet,
                       text: String(localized: "Here's what we found and the plan."),
                       attachment: .diagnosis(Diagnosis(
                           title: String(localized: "Mild gastritis"),
                           findings: [String(localized: "Slight dehydration"),
                                      String(localized: "Tender stomach on palpation"),
                                      String(localized: "Normal temperature (38.6 °C)")],
                           plan: String(localized: "IV fluids today, soft food for 5 days and a recheck next week."),
                           medications: [.init(name: "Maropitant", dose: String(localized: "1 tablet daily · 3 days")),
                                         .init(name: "Omeprazole", dose: String(localized: "½ tablet before breakfast · 5 days"))],
                           followUp: Calendar.current.date(byAdding: .day, value: 7, to: now))),
                       date: ago(95)),
            ChatUpdate(author: vet, date: ago(70), stage: .treatment),
        ]
        let family = coOwners
        if let first = family.first {
            items.append(ChatUpdate(author: first.name,
                                    text: String(localized: "Can he drink water normally?"), date: ago(65)))
            items.append(ChatUpdate(author: vet,
                                    text: String(localized: "Yes, small amounts every hour is perfect."), date: ago(62)))
        }
        if let voice = ChatSamples.voiceNote() {
            items.append(ChatUpdate(author: vet, attachment: .audio(url: voice, duration: 9), date: ago(40)))
        }
        items.append(ChatUpdate(author: vet, date: ago(6), stage: .recovery))
        var recovery = ChatUpdate(author: vet,
                                  text: String(localized: "\(petName) is feeling better. Still in recovery and under supervision. We're giving pain relief and soft food."),
                                  date: ago(4), reaction: "❤️")
        if let photo = pet?.photo { recovery.attachment = .photo(photo) }
        items.append(recovery)
        if family.count > 1 {
            items.append(ChatUpdate(author: family[1].name,
                                    text: String(localized: "Great news! I can pick him up after work."),
                                    date: ago(3), reaction: "👍"))
        }
        updates = items
        // El video se copia del paquete y se le saca la portada en segundo plano.
        Task {
            let resource = pet?.species == .dog ? "max-play" : "milo-play"
            guard let video = await ChatSamples.video(named: resource) else { return }
            let clip = ChatUpdate(author: vet, text: String(localized: "A short video from this morning's walk around the ward."),
                                  attachment: .video(video), date: ago(25))
            withAnimation(.snappy) {
                let index = updates.firstIndex { $0.date > clip.date } ?? updates.endIndex
                updates.insert(clip, at: index)
            }
        }
    }
}

#Preview {
    NavigationStack { VetChatView(vet: "Dr. Ana Reyes", petName: "Milo") }
        .environment(PetStore.preview)
}

// MARK: - Piezas del hilo

/// Nota de voz como en WhatsApp: reproducir, onda que se llena con el avance, tiempo y velocidad.
private struct VoiceNoteView: View {
    let url: URL
    let duration: TimeInterval
    let player: VoicePlayer

    private static let bars: [CGFloat] = [6, 10, 16, 12, 20, 14, 8, 18, 22, 12, 9, 16, 24, 14, 10, 18, 12, 8, 14, 20, 10, 16, 12, 7, 11, 15]

    var body: some View {
        TimelineView(.animation(minimumInterval: 0.1, paused: player.playingURL != url)) { _ in
            let progress = player.progress(of: url)
            let isPlaying = player.playingURL == url
            HStack(spacing: 10) {
                Button { player.toggle(url) } label: {
                    Image(systemName: isPlaying ? "pause.fill" : "play.fill")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 40, height: 40)
                        .background(Theme.green, in: Circle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Text(isPlaying ? "Pause" : "Play"))

                VStack(alignment: .leading, spacing: 4) {
                    HStack(alignment: .center, spacing: 2.5) {
                        ForEach(Self.bars.indices, id: \.self) { index in
                            let played = Double(index) / Double(Self.bars.count) < progress
                            Capsule()
                                .fill(played ? Theme.green : Color(.systemGray3))
                                .frame(width: 3, height: Self.bars[index])
                        }
                    }
                    .frame(height: 24)
                    Text(Duration.seconds(isPlaying ? player.elapsed(of: url) : duration),
                         format: .time(pattern: .minuteSecond))
                        .font(.caption2.monospacedDigit())
                        .foregroundStyle(.secondary)
                }

                Button(action: player.cycleRate) {
                    Text(verbatim: player.rate == 1 ? "1×" : (player.rate == 1.5 ? "1.5×" : "2×"))
                        .font(.caption.weight(.bold))
                        .foregroundStyle(Theme.greenDark)
                        .frame(width: 38, height: 26)
                        .background(Theme.greenLight, in: Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Text("Playback speed"))
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(Text("Voice note"))
    }
}

/// Documento como vista previa: la primera página del PDF y debajo nombre, páginas y tamaño.
private struct DocumentPreview: View {
    let url: URL
    let name: String
    let size: Int64
    let open: () -> Void

    @State private var thumbnail: UIImage?
    @State private var pages = 0

    var body: some View {
        Button(action: open) {
            VStack(alignment: .leading, spacing: 0) {
                Color(.secondarySystemBackground)
                    .frame(height: 150)
                    .overlay(alignment: .top) {
                        if let thumbnail {
                            Image(uiImage: thumbnail)
                                .resizable()
                                .scaledToFill()
                                .frame(height: 150, alignment: .top)
                                .clipped()
                        } else {
                            Image(systemName: "doc.richtext").font(.largeTitle).foregroundStyle(.tertiary)
                                .frame(maxHeight: .infinity)
                        }
                    }
                    .clipped()
                HStack(spacing: 10) {
                    Text(verbatim: url.pathExtension.uppercased())
                        .font(.caption2.weight(.heavy))
                        .foregroundStyle(.white)
                        .frame(width: 34, height: 34)
                        .background(Color(red: 0.86, green: 0.27, blue: 0.22),
                                    in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                    VStack(alignment: .leading, spacing: 2) {
                        Text(verbatim: name)
                            .font(.subheadline.weight(.semibold))
                            .lineLimit(1)
                        Group {
                            if pages > 0 {
                                Text("\(pages) pages · \(Text(size, format: .byteCount(style: .file)))")
                            } else {
                                Text(size, format: .byteCount(style: .file))
                            }
                        }
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    }
                    Spacer(minLength: 0)
                }
                .padding(10)
                .background(Color(.tertiarySystemBackground))
            }
            .foregroundStyle(.primary)
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(Color(.systemGray4).opacity(0.7), lineWidth: 1))
        }
        .buttonStyle(.plain)
        .frame(width: 270)
        .task {
            guard let document = PDFDocument(url: url) else { return }
            pages = document.pageCount
            thumbnail = document.page(at: 0)?.thumbnail(of: CGSize(width: 540, height: 700), for: .mediaBox)
        }
    }
}

/// Tarjeta del diagnóstico: título, hallazgos, plan, medicamentos y control.
private struct DiagnosisView: View {
    let diagnosis: Diagnosis

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                Image(systemName: "stethoscope")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.green)
                    .frame(width: 32, height: 32)
                    .background(Theme.greenLight, in: Circle())
                VStack(alignment: .leading, spacing: 1) {
                    Text("Diagnosis")
                        .font(.caption2.weight(.bold))
                        .textCase(.uppercase)
                        .foregroundStyle(.secondary)
                    Text(verbatim: diagnosis.title)
                        .font(.headline)
                }
            }
            section("Findings") {
                ForEach(diagnosis.findings, id: \.self) { finding in
                    Label {
                        Text(verbatim: finding)
                    } icon: {
                        Circle().fill(Theme.green).frame(width: 5, height: 5)
                    }
                    .font(.footnote)
                }
            }
            section("Plan") {
                Text(verbatim: diagnosis.plan).font(.footnote)
            }
            section("Medications") {
                ForEach(diagnosis.medications, id: \.name) { med in
                    HStack(alignment: .firstTextBaseline) {
                        Image(systemName: "pills").font(.caption).foregroundStyle(Theme.green)
                        VStack(alignment: .leading, spacing: 1) {
                            Text(verbatim: med.name).font(.footnote.weight(.semibold))
                            Text(verbatim: med.dose).font(.caption).foregroundStyle(.secondary)
                        }
                    }
                }
            }
            if let followUp = diagnosis.followUp {
                Label {
                    Text("Recheck \(Text(followUp, format: .dateTime.weekday(.wide).day().month(.abbreviated)))")
                } icon: {
                    IconlyImage(.calendar, style: .bold, size: 14)
                }
                .font(.footnote.weight(.semibold))
                .foregroundStyle(Theme.greenDark)
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(Theme.greenLight, in: Capsule())
            }
        }
        .padding(12)
        .frame(width: 262, alignment: .leading)
        .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    private func section<Content: View>(_ title: LocalizedStringKey, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title).font(.caption.weight(.semibold)).foregroundStyle(.secondary)
            content()
        }
    }
}

// MARK: - Multimedia

/// Fotos y videos, documentos y audios del hilo, como "Multimedia, enlaces y documentos" de
/// WhatsApp.
struct ChatGalleryView: View {
    let updates: [ChatUpdate]
    let player: VoicePlayer
    let onOpenVideo: (PetMedia) -> Void
    let onOpenDocument: (URL) -> Void

    private enum Tab: CaseIterable {
        case media, docs, audio

        var title: LocalizedStringResource {
            switch self {
            case .media: "Photos & videos"
            case .docs: "Documents"
            case .audio: "Audio"
            }
        }
    }

    private struct PhotoBox: Identifiable {
        let id = UUID()
        let data: Data
    }

    @State private var tab = Tab.media
    @State private var openedPhoto: PhotoBox?

    private var items: [(update: ChatUpdate, content: ChatContent)] {
        updates.compactMap { update in update.attachment.map { (update, $0) } }.reversed()
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                Picker("Type", selection: $tab) {
                    ForEach(Tab.allCases, id: \.self) { Text($0.title).tag($0) }
                }
                .pickerStyle(.segmented)

                switch tab {
                case .media: mediaGrid
                case .docs: docsList
                case .audio: audioList
                }
            }
            .padding(16)
        }
        .scrollIndicators(.hidden)
        .background(Color(.systemGroupedBackground))
        .navigationTitle("Media")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.visible, for: .navigationBar)
        .fullScreenCover(item: $openedPhoto) { box in
            ZStack(alignment: .topTrailing) {
                Color.black.ignoresSafeArea()
                if let image = UIImage(data: box.data) {
                    Image(uiImage: image).resizable().scaledToFit()
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
                Button { openedPhoto = nil } label: {
                    Image(systemName: "xmark").font(.headline).foregroundStyle(.white)
                        .frame(width: 44, height: 44).glassBackground(in: Circle())
                }
                .padding()
                .accessibilityLabel(Text("Close"))
            }
        }
    }

    private var mediaGrid: some View {
        let media = items.filter {
            switch $0.content {
            case .photo, .video: true
            default: false
            }
        }
        return Group {
            if media.isEmpty {
                empty("No photos or videos yet")
            } else {
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 4), count: 3), spacing: 4) {
                    ForEach(media, id: \.update.id) { item in
                        Button {
                            switch item.content {
                            case .photo(let data): openedPhoto = PhotoBox(data: data)
                            case .video(let video): onOpenVideo(video)
                            default: break
                            }
                        } label: {
                            Color.clear
                                .aspectRatio(1, contentMode: .fit)
                                .overlay { thumbnail(item.content) }
                                .overlay(alignment: .bottomLeading) {
                                    if case .video = item.content {
                                        Image(systemName: "video.fill")
                                            .font(.caption2)
                                            .foregroundStyle(.white)
                                            .padding(6)
                                    }
                                }
                                .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    @ViewBuilder private func thumbnail(_ content: ChatContent) -> some View {
        switch content {
        case .photo(let data):
            if let image = UIImage(data: data) { Image(uiImage: image).resizable().scaledToFill() }
        case .video(let video):
            if let image = UIImage(data: video.image) { Image(uiImage: image).resizable().scaledToFill() }
        default:
            EmptyView()
        }
    }

    private var docsList: some View {
        let docs = items.compactMap { item -> (update: ChatUpdate, url: URL, name: String, size: Int64)? in
            if case .document(let url, let name, let size) = item.content { (item.update, url, name, size) } else { nil }
        }
        return VStack(spacing: 10) {
            if docs.isEmpty { empty("No documents yet") }
            ForEach(docs, id: \.update.id) { doc in
                Button { onOpenDocument(doc.url) } label: {
                    HStack(spacing: 12) {
                        Text(verbatim: doc.url.pathExtension.uppercased())
                            .font(.caption2.weight(.heavy))
                            .foregroundStyle(.white)
                            .frame(width: 40, height: 40)
                            .background(Color(red: 0.86, green: 0.27, blue: 0.22),
                                        in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                        VStack(alignment: .leading, spacing: 2) {
                            Text(verbatim: doc.name).font(.subheadline.weight(.semibold)).lineLimit(1)
                            Text("\(Text(doc.size, format: .byteCount(style: .file))) · \(Text(doc.update.date, format: .dateTime.day().month(.abbreviated)))")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                    }
                    .foregroundStyle(.primary)
                    .padding(12)
                    .background(Color(.systemBackground))
                    .cardStyle(cornerRadius: 16)
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var audioList: some View {
        let notes = items.compactMap { item -> (update: ChatUpdate, url: URL, duration: TimeInterval)? in
            if case .audio(let url, let duration) = item.content { (item.update, url, duration) } else { nil }
        }
        return VStack(spacing: 10) {
            if notes.isEmpty { empty("No audio yet") }
            ForEach(notes, id: \.update.id) { note in
                VStack(alignment: .leading, spacing: 6) {
                    Text("\(Text(verbatim: note.update.author ?? String(localized: "You"))) · \(Text(note.update.date, format: .dateTime.day().month(.abbreviated).hour().minute()))")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                    VoiceNoteView(url: note.url, duration: note.duration, player: player)
                }
                .padding(12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color(.systemBackground))
                .cardStyle(cornerRadius: 16)
            }
        }
    }

    private func empty(_ text: LocalizedStringKey) -> some View {
        Text(text)
            .font(.subheadline)
            .foregroundStyle(.secondary)
            .frame(maxWidth: .infinity)
            .padding(.top, 60)
    }
}
