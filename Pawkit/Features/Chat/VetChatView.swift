import AVKit
import PhotosUI
import QuickLook
import SwiftUI

/// Lo que puede llevar un mensaje del chat.
enum ChatContent: Equatable {
    case text(String)
    case photo(Data)
    case video(PetMedia)
    case document(url: URL, name: String, size: Int64)
    case audio(url: URL, duration: TimeInterval)
    /// Evaluación del veterinario: prioridad y siguiente paso.
    case triage(TriageSummary)
    /// Tarjeta de la cita, con su estado.
    case appointment(AppointmentCard)
}

struct ChatMessage: Identifiable, Equatable {
    let id = UUID()
    let fromVet: Bool
    var content: ChatContent
    let date: Date
}

struct TriageSummary: Equatable {
    enum Priority { case routine, soon, urgent }
    let petName: String
    let reason: VisitReason
    let priority: Priority
    let attachments: Int
}

struct AppointmentCard: Equatable {
    enum Status { case pending, confirmed }
    let petName: String
    let vet: String
    let reason: VisitReason
    let date: Date
    var status: Status
}

enum VisitReason: CaseIterable, Equatable {
    case checkup, vaccines, sick, injury, skin, followUp

    var title: LocalizedStringResource {
        switch self {
        case .checkup: "Check-up"
        case .vaccines: "Vaccines"
        case .sick: "Feeling sick"
        case .injury: "Injury"
        case .skin: "Skin or ears"
        case .followUp: "Follow-up"
        }
    }

    var symbol: String {
        switch self {
        case .checkup: "stethoscope"
        case .vaccines: "syringe"
        case .sick: "thermometer.medium"
        case .injury: "bandage"
        case .skin: "ear"
        case .followUp: "arrow.triangle.2.circlepath"
        }
    }

    /// Motivos en los que el veterinario pide detalles, fotos o videos.
    var needsDetails: Bool { [.sick, .injury, .skin].contains(self) }
}

/// Chat con el veterinario que arma la cita paso a paso: mascota, motivo, síntomas con fotos,
/// videos, documentos o notas de voz, desde cuándo, evaluación de prioridad, horario y la
/// tarjeta de la cita con su estado. Las respuestas del veterinario son guiadas (sin servidor).
struct VetChatView: View {
    let vet: String
    let petName: String

    enum Step: Int, CaseIterable {
        case pet, reason, details, duration, schedule, done

        var title: LocalizedStringResource {
            switch self {
            case .pet: "Pet"
            case .reason: "Reason"
            case .details: "Details"
            case .duration: "Timing"
            case .schedule: "Schedule"
            case .done: "Booked"
            }
        }
    }

    /// Desde cuándo pasa lo que se consulta.
    private enum Onset: CaseIterable {
        case today, fewDays, overWeek

        var title: LocalizedStringResource {
            switch self {
            case .today: "Since today"
            case .fewDays: "A few days"
            case .overWeek: "Over a week"
            }
        }
    }

    @Environment(PetStore.self) private var store
    @AppStorage(UserProfile.nameKey) private var fullName = ""

    @State private var messages: [ChatMessage] = []
    @State private var step = Step.pet
    @State private var vetTyping = false
    @State private var draft = ""
    @State private var chosenPet = ""
    @State private var reason: VisitReason?
    @State private var attachments = 0

    @State private var photoItems: [PhotosPickerItem] = []
    @State private var picksMedia = false
    @State private var importsDocument = false
    @State private var recorder = VoiceRecorder()
    @State private var player = VoicePlayer()
    @State private var playingVideo: PetMedia?
    @State private var previewDocument: URL?

    private var trimmedDraft: String { draft.trimmingCharacters(in: .whitespacesAndNewlines) }

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(spacing: 12) {
                    dayPill
                    ForEach(messages) { message in
                        bubble(message).id(message.id)
                    }
                    if vetTyping {
                        typingIndicator.id("typing")
                    }
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 12)
            }
            .scrollIndicators(.hidden)
            .scrollDismissesKeyboard(.interactively)
            .onChange(of: messages.count) { scrollToEnd(proxy) }
            .onChange(of: vetTyping) { scrollToEnd(proxy) }
        }
        .background(Color(.systemGroupedBackground))
        .safeAreaInset(edge: .top, spacing: 0) { progressBar }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            VStack(spacing: 10) {
                quickReplies
                composer
            }
            .padding(.top, 8)
            .padding(.bottom, 8)
            .background(Color(.systemGroupedBackground).opacity(0.96))
        }
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.visible, for: .navigationBar)
        .toolbar {
            ToolbarItem(placement: .principal) {
                VStack(spacing: 1) {
                    Text(verbatim: vet)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.primary)
                    Text(vetTyping ? "Typing…" : "Online")
                        .font(.caption)
                        .foregroundStyle(Theme.green)
                }
            }
            ToolbarItem(placement: .topBarTrailing) {
                Text(verbatim: UserProfile.initials(from: vet.replacingOccurrences(of: "Dr. ", with: "")))
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.white)
                    .frame(width: 36, height: 36)
                    .background(LinearGradient(colors: [Theme.green, Theme.greenDark],
                                               startPoint: .topLeading, endPoint: .bottomTrailing), in: Circle())
                    .accessibilityLabel(Text(verbatim: vet))
            }
        }
        .onAppear(perform: start)
        .photosPicker(isPresented: $picksMedia, selection: $photoItems, maxSelectionCount: 5,
                      matching: .any(of: [.images, .videos]))
        .onChange(of: photoItems) { sendLibraryItems() }
        .fileImporter(isPresented: $importsDocument, allowedContentTypes: ChatFiles.documentTypes) { result in
            if case .success(let url) = result, let doc = ChatFiles.importDocument(url) {
                sendFromUser(.document(url: doc.url, name: doc.name, size: doc.size))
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

    private func scrollToEnd(_ proxy: ScrollViewProxy) {
        withAnimation(.snappy) {
            if vetTyping { proxy.scrollTo("typing", anchor: .bottom) } else { proxy.scrollTo(messages.last?.id, anchor: .bottom) }
        }
    }

    // MARK: - Estado

    /// Pasos de la cita, del primero al último; el actual en verde.
    private var progressBar: some View {
        HStack(spacing: 6) {
            ForEach(Step.allCases, id: \.self) { item in
                VStack(spacing: 5) {
                    Capsule()
                        .fill(item.rawValue <= step.rawValue ? Theme.green : Color(.systemGray5))
                        .frame(height: 4)
                    Text(item.title)
                        .font(.caption2.weight(item == step ? .bold : .medium))
                        .foregroundStyle(item == step ? Theme.greenDark : .secondary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                }
                .frame(maxWidth: .infinity)
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, 6)
        .padding(.bottom, 10)
        .background(Color(.systemGroupedBackground))
        .animation(.snappy, value: step)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("Step \(step.rawValue + 1) of \(Step.allCases.count): \(Text(step.title))"))
    }

    private var dayPill: some View {
        Text("Today")
            .font(.footnote.weight(.medium))
            .foregroundStyle(.secondary)
            .padding(.horizontal, 16)
            .padding(.vertical, 6)
            .background(Color(.systemBackground), in: Capsule())
            .cardStyle(in: Capsule())
            .padding(.top, 8)
    }

    private var typingIndicator: some View {
        HStack {
            TimelineView(.animation(minimumInterval: 0.3)) { context in
                let phase = Int(context.date.timeIntervalSinceReferenceDate / 0.3) % 3
                HStack(spacing: 5) {
                    ForEach(0..<3, id: \.self) { index in
                        Circle()
                            .fill(Color.secondary.opacity(index == phase ? 0.9 : 0.35))
                            .frame(width: 7, height: 7)
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
            .background(Color(.systemBackground), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
            .cardStyle(in: RoundedRectangle(cornerRadius: 22, style: .continuous))
            Spacer()
        }
        .transition(.opacity)
    }

    // MARK: - Mensajes

    @ViewBuilder private func bubble(_ message: ChatMessage) -> some View {
        switch message.content {
        case .triage(let summary):
            triageCard(summary)
        case .appointment(let card):
            appointmentCard(card)
        default:
            HStack {
                if !message.fromVet { Spacer(minLength: 56) }
                VStack(alignment: .leading, spacing: 8) {
                    bubbleContent(message)
                    Text(message.date, format: .dateTime.hour().minute())
                        .font(.caption2)
                        .opacity(0.65)
                }
                .foregroundStyle(message.fromVet ? Color.primary : .white)
                .padding(.horizontal, 14)
                .padding(.vertical, 12)
                .background(message.fromVet ? AnyShapeStyle(Color(.systemBackground)) : AnyShapeStyle(Theme.green),
                            in: RoundedRectangle(cornerRadius: 22, style: .continuous))
                .cardStyle(in: RoundedRectangle(cornerRadius: 22, style: .continuous),
                           border: message.fromVet ? Color(.systemGray4).opacity(0.7) : .clear)
                if message.fromVet { Spacer(minLength: 56) }
            }
            .transition(.move(edge: .bottom).combined(with: .opacity))
        }
    }

    @ViewBuilder private func bubbleContent(_ message: ChatMessage) -> some View {
        switch message.content {
        case .text(let text):
            Text(verbatim: text)
                .font(.subheadline)
                .fixedSize(horizontal: false, vertical: true)
        case .photo(let data):
            if let image = UIImage(data: data) {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
                    .frame(width: 200, height: 200)
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            }
        case .video(let media):
            Button { playingVideo = media } label: {
                ZStack {
                    if let image = UIImage(data: media.image) {
                        Image(uiImage: image).resizable().scaledToFill()
                    }
                    Image(systemName: "play.fill")
                        .font(.title3)
                        .foregroundStyle(.white)
                        .frame(width: 44, height: 44)
                        .background(.black.opacity(0.4), in: Circle())
                }
                .frame(width: 200, height: 200)
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Text("Video"))
        case .document(let url, let name, let size):
            Button { previewDocument = url } label: {
                HStack(spacing: 10) {
                    Image(systemName: "doc.fill")
                        .font(.title3)
                        .frame(width: 40, height: 40)
                        .background(.white.opacity(0.2), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                    VStack(alignment: .leading, spacing: 2) {
                        Text(verbatim: name)
                            .font(.subheadline.weight(.semibold))
                            .lineLimit(1)
                        Text(Int64(size), format: .byteCount(style: .file))
                            .font(.caption)
                            .opacity(0.75)
                    }
                }
                .frame(maxWidth: 220, alignment: .leading)
            }
            .buttonStyle(.plain)
        case .audio(let url, let duration):
            Button { player.toggle(url) } label: {
                HStack(spacing: 10) {
                    Image(systemName: player.playingURL == url ? "pause.fill" : "play.fill")
                        .font(.subheadline)
                        .frame(width: 34, height: 34)
                        .background(.white.opacity(0.22), in: Circle())
                    // Onda estática de la nota de voz.
                    HStack(spacing: 3) {
                        ForEach(0..<18, id: \.self) { index in
                            Capsule()
                                .frame(width: 3, height: CGFloat([8, 14, 20, 12, 18, 10, 22, 16, 9][index % 9]))
                        }
                    }
                    .opacity(0.85)
                    Text(Duration.seconds(duration), format: .time(pattern: .minuteSecond))
                        .font(.caption.monospacedDigit())
                }
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Text("Voice note"))
        case .triage, .appointment:
            EmptyView()
        }
    }

    private func triageCard(_ summary: TriageSummary) -> some View {
        let (label, color): (LocalizedStringResource, Color) = switch summary.priority {
        case .routine: ("Routine", Theme.green)
        case .soon: ("See soon", .orange)
        case .urgent: ("Urgent", .red)
        }
        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                Label("Assessment", systemImage: "waveform.path.ecg")
                    .font(.subheadline.weight(.semibold))
                Spacer()
                Text(label)
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(color, in: Capsule())
            }
            Divider()
            row("Pet", Text(verbatim: summary.petName))
            row("Reason", Text(summary.reason.title))
            row("Files shared", Text(summary.attachments, format: .number))
        }
        .padding(14)
        .background(Color(.systemBackground))
        .cardStyle(cornerRadius: 20)
        .transition(.scale(scale: 0.95).combined(with: .opacity))
    }

    private func appointmentCard(_ card: AppointmentCard) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                IconlyImage(.calendar, style: .bold, size: 20)
                    .foregroundStyle(Theme.green)
                Text("Appointment")
                    .font(.subheadline.weight(.semibold))
                Spacer()
                Label {
                    Text(card.status == .pending ? "Pending" : "Confirmed")
                } icon: {
                    Image(systemName: card.status == .pending ? "clock" : "checkmark.circle.fill")
                }
                .font(.caption.weight(.bold))
                .foregroundStyle(card.status == .pending ? Color.orange : Theme.greenDark)
                .padding(.horizontal, 10)
                .padding(.vertical, 4)
                .background((card.status == .pending ? Color.orange : Theme.green).opacity(0.14), in: Capsule())
                .contentTransition(.opacity)
            }
            Text(card.date, format: .dateTime.weekday(.wide).day().month(.wide).hour().minute())
                .font(.headline)
            Divider()
            row("Pet", Text(verbatim: card.petName))
            row("Reason", Text(card.reason.title))
            row("Vet", Text(verbatim: card.vet))
        }
        .padding(14)
        .background(Color(.systemBackground))
        .cardStyle(cornerRadius: 20)
        .transition(.scale(scale: 0.95).combined(with: .opacity))
    }

    private func row(_ label: LocalizedStringKey, _ value: Text) -> some View {
        HStack {
            Text(label).font(.footnote).foregroundStyle(.secondary)
            Spacer()
            value.font(.footnote.weight(.semibold))
        }
    }

    // MARK: - Respuestas rápidas

    private struct Reply: Identifiable {
        let id = UUID()
        let title: Text
        var symbol: String?
        var pet: Pet?
        let action: () -> Void
    }

    private var replies: [Reply] {
        guard !vetTyping else { return [] }
        switch step {
        case .pet:
            let pets = store.pets
            if pets.isEmpty {
                return [Reply(title: Text(verbatim: petName)) { choosePet(petName) }]
            }
            return pets.map { pet in Reply(title: Text(verbatim: pet.name), pet: pet) { choosePet(pet.name) } }
        case .reason:
            return VisitReason.allCases.map { item in Reply(title: Text(item.title), symbol: item.symbol) { chooseReason(item) } }
        case .details:
            return [Reply(title: Text("That's everything"), symbol: "checkmark") { finishDetails() }]
        case .duration:
            return Onset.allCases.map { item in Reply(title: Text(item.title)) { chooseDuration(item) } }
        case .schedule:
            return Self.slots.map { slot in
                Reply(title: Text(slot, format: .dateTime.weekday(.abbreviated).hour().minute())) { chooseSlot(slot) }
            }
        case .done:
            return []
        }
    }

    private var quickReplies: some View {
        ScrollView(.horizontal) {
            HStack(spacing: 8) {
                ForEach(replies) { reply in
                    Button(action: reply.action) {
                        HStack(spacing: 6) {
                            if let pet = reply.pet {
                                PetAvatar(pet: pet, size: 24)
                            } else if let symbol = reply.symbol {
                                Image(systemName: symbol).font(.caption.weight(.semibold))
                            }
                            reply.title
                        }
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Theme.greenDark)
                        .padding(.leading, reply.pet == nil ? 14 : 6)
                        .padding(.trailing, 14)
                        .frame(height: 38)
                        .background(Color(.systemBackground), in: Capsule())
                        .cardStyle(in: Capsule(), border: Theme.green.opacity(0.45))
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 2)
        }
        .scrollIndicators(.hidden)
        .frame(height: replies.isEmpty ? 0 : 44)
        .opacity(replies.isEmpty ? 0 : 1)
        .animation(.snappy, value: step)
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
                    TextField("Type a message", text: $draft, axis: .vertical)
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
                        Image(systemName: recorder.isRecording ? "stop.fill" : "mic.fill")
                            .font(.headline)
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
    }

    private func primaryAction() {
        if !trimmedDraft.isEmpty {
            sendFromUser(.text(trimmedDraft))
            draft = ""
        } else if recorder.isRecording {
            if let note = recorder.stop() { sendFromUser(.audio(url: note.url, duration: note.duration)) }
        } else {
            Task { _ = await recorder.start() }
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
                        sendFromUser(.video(video))
                    }
                } else if let data = try? await item.loadTransferable(type: Data.self),
                          let jpeg = UIImage(data: data)?.downscaledJPEG(maxSide: 800) {
                    sendFromUser(.photo(jpeg))
                }
            }
        }
    }

    // MARK: - Conversación guiada

    private static var slots: [Date] {
        let calendar = Calendar.current
        let tomorrow = calendar.startOfDay(for: calendar.date(byAdding: .day, value: 1, to: .now) ?? .now)
        return [(0, 9, 30), (0, 15, 0), (1, 11, 0), (2, 10, 30)].compactMap { day, hour, minute in
            calendar.date(byAdding: DateComponents(day: day, hour: hour, minute: minute), to: tomorrow)
        }
    }

    private func start() {
        guard messages.isEmpty else { return }
        chosenPet = petName
        let name = UserProfile.splitName(fullName).first
        let greeting = name.isEmpty
            ? String(localized: "Hi! I'm here to help you book a visit. Which pet is this for?")
            : String(localized: "Hi \(name)! I'm here to help you book a visit. Which pet is this for?")
        messages = [ChatMessage(fromVet: true, content: .text(greeting), date: .now)]
    }

    private func sendFromUser(_ content: ChatContent) {
        withAnimation(.snappy) { messages.append(ChatMessage(fromVet: false, content: content, date: .now)) }
        switch content {
        case .photo, .video, .document, .audio:
            attachments += 1
            if step == .details {
                vetSays(String(localized: "Got it, thanks. Send anything else that helps, or tap \"That's everything\"."))
            }
        default:
            break
        }
    }

    /// El veterinario "escribe" un momento y responde.
    private func vetSays(_ text: String, then next: Step? = nil, extra: ChatContent? = nil) {
        withAnimation(.snappy) { vetTyping = true }
        Task {
            try? await Task.sleep(for: .milliseconds(900))
            withAnimation(.snappy) {
                vetTyping = false
                if let extra { messages.append(ChatMessage(fromVet: true, content: extra, date: .now)) }
                messages.append(ChatMessage(fromVet: true, content: .text(text), date: .now))
                if let next { step = next }
            }
        }
    }

    private func choosePet(_ name: String) {
        chosenPet = name
        sendFromUser(.text(name))
        vetSays(String(localized: "What's the reason for \(name)'s visit?"), then: .reason)
    }

    private func chooseReason(_ value: VisitReason) {
        reason = value
        sendFromUser(.text(String(localized: value.title)))
        if value.needsDetails {
            vetSays(String(localized: "Tell me what you've noticed. Photos, videos, documents like lab results, or a voice note all help with the diagnosis."),
                    then: .details)
        } else {
            vetSays(String(localized: "Perfect. Here are my next available times:"), then: .schedule)
        }
    }

    private func finishDetails() {
        sendFromUser(.text(String(localized: "That's everything")))
        vetSays(String(localized: "How long has this been going on?"), then: .duration)
    }

    private func chooseDuration(_ value: Onset) {
        sendFromUser(.text(String(localized: value.title)))
        let priority: TriageSummary.Priority = switch (reason, value) {
        case (.injury, .today), (.sick, .today): .urgent
        case (_, .overWeek): .routine
        default: .soon
        }
        let summary = TriageSummary(petName: chosenPet, reason: reason ?? .checkup, priority: priority,
                                    attachments: attachments)
        vetSays(String(localized: "Thanks, I've reviewed everything. Here are my next available times:"),
                then: .schedule, extra: .triage(summary))
    }

    private func chooseSlot(_ date: Date) {
        sendFromUser(.text(date.formatted(.dateTime.weekday(.wide).hour().minute())))
        let card = AppointmentCard(petName: chosenPet, vet: vet, reason: reason ?? .checkup, date: date, status: .pending)
        vetSays(String(localized: "Done! I've requested the appointment. I'll confirm it in a moment."),
                then: .done, extra: .appointment(card))
        // La clínica confirma unos segundos después: el estado de la tarjeta cambia.
        Task {
            try? await Task.sleep(for: .seconds(3))
            withAnimation(.snappy) {
                if let index = messages.lastIndex(where: { if case .appointment = $0.content { true } else { false } }),
                   case .appointment(var confirmed) = messages[index].content {
                    confirmed.status = .confirmed
                    messages[index].content = .appointment(confirmed)
                }
            }
            SoftChime.shared.play(.success)
            vetSays(String(localized: "Your appointment is confirmed. See you soon!"))
        }
    }
}

#Preview {
    NavigationStack { VetChatView(vet: "Dr. Ana Reyes", petName: "Milo") }
        .environment(PetStore.preview)
}
