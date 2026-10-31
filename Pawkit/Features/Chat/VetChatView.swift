import AVKit
import PhotosUI
import QuickLook
import SwiftUI

/// Lo que puede llevar una publicación del hilo.
enum ChatContent: Equatable {
    case photo(Data)
    case video(PetMedia)
    case document(url: URL, name: String, size: Int64)
    case audio(url: URL, duration: TimeInterval)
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
                    ForEach(updates) { update in
                        Group {
                            if let stage = update.stage { statusMessage(stage, date: update.date) } else { card(update) }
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
        .safeAreaInset(edge: .bottom, spacing: 0) { composer }
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.visible, for: .navigationBar)
        .toolbar {
            ToolbarItem(placement: .principal) {
                VStack(spacing: 1) {
                    Text(verbatim: petName)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.primary)
                    Text("With \(vet)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            ToolbarItem(placement: .topBarTrailing) {
                if let pet {
                    PetAvatar(pet: pet, size: 36)
                }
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
                        Text(verbatim: author)
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(Theme.greenDark)
                            .padding(.horizontal, 14)
                            .padding(.top, 10)
                            .padding(.bottom, update.attachment == nil ? 2 : 10)
                    }
                    if let attachment = update.attachment {
                        attachmentView(attachment)
                            .padding(.top, mine ? 4 : 0)
                    }
                    if let text = update.text {
                        Text(verbatim: text)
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

    private func authorAvatar(_ name: String) -> some View {
        Text(verbatim: UserProfile.initials(from: name.replacingOccurrences(of: "Dr. ", with: "")))
            .font(.caption2.weight(.bold))
            .foregroundStyle(.white)
            .frame(width: 30, height: 30)
            .background(LinearGradient(colors: [Theme.green, Theme.greenDark],
                                       startPoint: .topLeading, endPoint: .bottomTrailing), in: Circle())
            .accessibilityHidden(true)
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
            Button { previewDocument = url } label: {
                HStack(spacing: 12) {
                    Image(systemName: "doc.text.fill")
                        .font(.title3)
                        .foregroundStyle(Theme.green)
                        .frame(width: 44, height: 44)
                        .background(Theme.greenLight, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    VStack(alignment: .leading, spacing: 2) {
                        Text(verbatim: name)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.primary)
                            .lineLimit(1)
                        Text(Int64(size), format: .byteCount(style: .file))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(.secondary)
                }
                .padding(12)
                .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                .padding(.horizontal, 14)
            }
            .buttonStyle(.plain)
        case .audio(let url, let duration):
            Button { player.toggle(url) } label: {
                HStack(spacing: 12) {
                    Image(systemName: player.playingURL == url ? "pause.fill" : "play.fill")
                        .font(.subheadline)
                        .foregroundStyle(.white)
                        .frame(width: 38, height: 38)
                        .background(Theme.green, in: Circle())
                    HStack(spacing: 3) {
                        ForEach(0..<24, id: \.self) { index in
                            Capsule()
                                .fill(Theme.green.opacity(0.7))
                                .frame(width: 3, height: CGFloat([8, 14, 20, 12, 18, 10, 22, 16, 9][index % 9]))
                        }
                    }
                    Spacer()
                    Text(Duration.seconds(duration), format: .time(pattern: .minuteSecond))
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(.secondary)
                }
                .padding(12)
                .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                .padding(.horizontal, 14)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Text("Voice note"))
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

    /// Avances de ejemplo del veterinario sobre la mascota de la cita.
    private func loadDemo() {
        guard updates.isEmpty else { return }
        let now = Date.now
        func ago(_ minutes: Double) -> Date { now.addingTimeInterval(-minutes * 60) }
        var items = [
            ChatUpdate(author: vet, date: ago(181), stage: .checkedIn),
            ChatUpdate(author: vet,
                       text: String(localized: "\(petName) checked in and is calm. We'll start the exam shortly."),
                       date: ago(180)),
            ChatUpdate(author: "Dr. Luis Mejía",
                       text: String(localized: "Blood test results are in. Everything looks within the normal range."),
                       attachment: Self.demoReport(for: petName).map { .document(url: $0.url, name: $0.name, size: $0.size) },
                       date: ago(120)),
            ChatUpdate(author: vet, date: ago(60), stage: .treatment),
            ChatUpdate(author: vet, date: ago(5), stage: .recovery),
        ]
        var recovery = ChatUpdate(author: vet,
                                  text: String(localized: "\(petName) is feeling better. Still in recovery and under supervision. We're giving pain relief and soft food."),
                                  date: ago(4), reaction: "❤️")
        if let photo = pet?.photo { recovery.attachment = .photo(photo) }
        items.append(recovery)
        updates = items
    }

    /// PDF de ejemplo con resultados, para mostrar cómo se ve un documento del veterinario.
    private static func demoReport(for petName: String) -> (url: URL, name: String, size: Int64)? {
        let name = String(localized: "Blood test – \(petName).pdf")
        let url = URL.temporaryDirectory.appending(path: name)
        let renderer = UIGraphicsPDFRenderer(bounds: CGRect(x: 0, y: 0, width: 612, height: 792))
        try? renderer.writePDF(to: url) { context in
            context.beginPage()
            let title = String(localized: "Blood test results – \(petName)") as NSString
            title.draw(at: CGPoint(x: 48, y: 56), withAttributes: [.font: UIFont.boldSystemFont(ofSize: 22)])
            let body = String(localized: "All values within the normal range.") as NSString
            body.draw(at: CGPoint(x: 48, y: 100), withAttributes: [.font: UIFont.systemFont(ofSize: 15)])
        }
        let size = (try? FileManager.default.attributesOfItem(atPath: url.path)[.size] as? Int64) ?? 0
        return size > 0 ? (url, name, size) : nil
    }
}

#Preview {
    NavigationStack { VetChatView(vet: "Dr. Ana Reyes", petName: "Milo") }
        .environment(PetStore.preview)
}
