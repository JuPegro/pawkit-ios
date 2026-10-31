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
    var liked = false
    var seen = true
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
}

/// Hilo de una cita, como Gemma Vet: el veterinario publica avances de la mascota (foto, video,
/// documento o nota de voz con texto) y el dueño reacciona, responde y sube lo suyo. Arriba, la
/// etapa en la que está la mascota. Los avances son de ejemplo hasta tener servidor.
struct VetChatView: View {
    let vet: String
    let petName: String

    @Environment(PetStore.self) private var store
    @State private var updates: [ChatUpdate] = []
    @State private var stage = CareStage.recovery
    @State private var draft = ""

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
                        card(update).id(update.id)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
            }
            .scrollIndicators(.hidden)
            .scrollDismissesKeyboard(.interactively)
            .onChange(of: updates.count) {
                withAnimation(.snappy) { proxy.scrollTo(updates.last?.id, anchor: .bottom) }
            }
        }
        .background(Color(.systemGroupedBackground))
        .safeAreaInset(edge: .top, spacing: 0) { statusBar }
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

    // MARK: - Estado

    /// Etapa actual de la mascota en la clínica; las ya pasadas en verde.
    private var statusBar: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Circle().fill(Theme.green).frame(width: 8, height: 8)
                Text("Status: \(Text(stage.title))")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Theme.greenDark)
                Spacer()
                if let last = updates.last {
                    Text("Updated \(Text(last.date, format: .relative(presentation: .named)))")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            HStack(spacing: 6) {
                ForEach(CareStage.allCases, id: \.self) { item in
                    VStack(spacing: 5) {
                        Capsule()
                            .fill(item.rawValue <= stage.rawValue ? Theme.green : Color(.systemGray5))
                            .frame(height: 4)
                        Text(item.title)
                            .font(.caption2.weight(item == stage ? .bold : .medium))
                            .foregroundStyle(item == stage ? Theme.greenDark : .secondary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                    }
                    .frame(maxWidth: .infinity)
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, 6)
        .padding(.bottom, 10)
        .background(Color(.systemGroupedBackground))
        .accessibilityElement(children: .combine)
    }

    // MARK: - Publicaciones

    private func card(_ update: ChatUpdate) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: 2) {
                Group {
                    if let author = update.author {
                        Text("Uploaded by \(Text(verbatim: author).fontWeight(.semibold))")
                    } else {
                        Text("Uploaded by \(Text("you").fontWeight(.semibold))")
                    }
                }
                .font(.footnote)
                .foregroundStyle(.secondary)
                Text(update.date, format: .relative(presentation: .named))
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Theme.green)
            }
            .padding(14)

            if let attachment = update.attachment {
                attachmentView(attachment)
            }

            if let text = update.text {
                Text(verbatim: text)
                    .font(.subheadline)
                    .foregroundStyle(.primary.opacity(0.85))
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.horizontal, 14)
                    .padding(.top, 12)
            }

            HStack {
                Button {
                    withAnimation(.snappy) { toggleLike(update) }
                } label: {
                    IconlyImage(.heart, style: update.liked ? .bold : .light, size: 22)
                        .foregroundStyle(update.liked ? .red : .secondary)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Text(update.liked ? "Liked" : "Like"))
                .sensoryFeedback(.selection, trigger: update.liked)
                Spacer()
                Image(systemName: "checkmark")
                    .overlay(Image(systemName: "checkmark").offset(x: 5))
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(update.seen ? Theme.green : Color.secondary.opacity(0.5))
                    .accessibilityLabel(Text(update.seen ? "Seen" : "Sent"))
            }
            .padding(14)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.systemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        .cardStyle(cornerRadius: 20)
        .transition(.move(edge: .bottom).combined(with: .opacity))
    }

    @ViewBuilder private func attachmentView(_ attachment: ChatContent) -> some View {
        switch attachment {
        case .photo(let data):
            if let image = UIImage(data: data) {
                Color.clear
                    .frame(height: 220)
                    .overlay { Image(uiImage: image).resizable().scaledToFill().allowsHitTesting(false) }
                    .clipped()
            }
        case .video(let media):
            Button { playingVideo = media } label: {
                Color.clear
                    .frame(height: 220)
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

    private func toggleLike(_ update: ChatUpdate) {
        guard let index = updates.firstIndex(where: { $0.id == update.id }) else { return }
        updates[index].liked.toggle()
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
            ChatUpdate(author: vet,
                       text: String(localized: "\(petName) checked in and is calm. We'll start the exam shortly."),
                       date: ago(180)),
            ChatUpdate(author: "Dr. Luis Mejía",
                       text: String(localized: "Blood test results are in. Everything looks within the normal range."),
                       attachment: Self.demoReport(for: petName).map { .document(url: $0.url, name: $0.name, size: $0.size) },
                       date: ago(120)),
        ]
        var recovery = ChatUpdate(author: vet,
                                  text: String(localized: "\(petName) is feeling better. Still in recovery and under supervision. We're giving pain relief and soft food."),
                                  date: ago(4), liked: true)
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
