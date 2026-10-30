import PhotosUI
import SwiftUI

/// Mensaje del chat con el veterinario: texto o foto, del veterinario o del usuario.
struct ChatMessage: Identifiable, Equatable {
    let id = UUID()
    let fromVet: Bool
    var text: String?
    var photo: Data?
    let date: Date
}

/// Chat con el veterinario de una cita: barra con el nombre y "En línea", los mensajes del día y
/// abajo el "+" para fotos, el campo y enviar. Por ahora los mensajes viven solo en la pantalla.
struct VetChatView: View {
    let vet: String
    let petName: String

    @AppStorage(UserProfile.nameKey) private var fullName = ""
    @State private var messages: [ChatMessage] = []
    @State private var draft = ""
    @State private var photoItem: PhotosPickerItem?
    @State private var picksPhoto = false
    @FocusState private var focused: Bool

    private var trimmedDraft: String { draft.trimmingCharacters(in: .whitespacesAndNewlines) }

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(spacing: 14) {
                    Text("Today")
                        .font(.footnote.weight(.medium))
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 6)
                        .background(Color(.systemBackground), in: Capsule())
                        .cardStyle(in: Capsule())
                        .padding(.top, 8)
                    ForEach(messages) { message in
                        bubble(message)
                            .id(message.id)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 12)
            }
            .scrollIndicators(.hidden)
            .scrollDismissesKeyboard(.interactively)
            .onChange(of: messages.count) {
                withAnimation(.snappy) { proxy.scrollTo(messages.last?.id, anchor: .bottom) }
            }
        }
        .background(Color(.systemGroupedBackground))
        .safeAreaInset(edge: .bottom, spacing: 0) { composer }
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.visible, for: .navigationBar)
        .toolbar {
            ToolbarItem(placement: .principal) {
                VStack(spacing: 1) {
                    Text(verbatim: vet)
                        .font(.subheadline.weight(.semibold))
                    Text("Online")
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
        .onAppear(perform: startConversation)
        .photosPicker(isPresented: $picksPhoto, selection: $photoItem, matching: .images)
        .onChange(of: photoItem) { sendPhoto() }
    }

    // MARK: - Mensajes

    private func bubble(_ message: ChatMessage) -> some View {
        HStack {
            if !message.fromVet { Spacer(minLength: 56) }
            VStack(alignment: .leading, spacing: 8) {
                if let data = message.photo, let image = UIImage(data: data) {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFill()
                        .frame(width: 200, height: 200)
                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                }
                if let text = message.text {
                    Text(verbatim: text)
                        .font(.subheadline)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Text(message.date, format: .dateTime.hour().minute())
                    .font(.caption2)
                    .opacity(0.65)
            }
            .foregroundStyle(message.fromVet ? Color.primary : .white)
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .background(message.fromVet ? AnyShapeStyle(Color(.systemBackground)) : AnyShapeStyle(Theme.green),
                        in: RoundedRectangle(cornerRadius: 22, style: .continuous))
            .cardStyle(in: RoundedRectangle(cornerRadius: 22, style: .continuous),
                       border: message.fromVet ? Color(.systemGray4).opacity(0.7) : .clear)
            if message.fromVet { Spacer(minLength: 56) }
        }
        .transition(.move(edge: .bottom).combined(with: .opacity))
    }

    private func startConversation() {
        guard messages.isEmpty else { return }
        let name = UserProfile.splitName(fullName).first
        let greeting = name.isEmpty
            ? String(localized: "Hi! I wanted to check in about \(petName). How have they been doing lately? Any changes in their appetite, energy, or behavior?")
            : String(localized: "Hi \(name)! I wanted to check in about \(petName). How have they been doing lately? Any changes in their appetite, energy, or behavior?")
        messages = [ChatMessage(fromVet: true, text: greeting,
                                date: Calendar.current.date(byAdding: .minute, value: -20, to: .now) ?? .now)]
    }

    // MARK: - Escribir

    private var composer: some View {
        HStack(spacing: 10) {
            Button { picksPhoto = true } label: {
                Image(systemName: "plus")
                    .font(.headline)
                    .foregroundStyle(.primary)
                    .frame(width: 46, height: 46)
                    .background(Color(.systemBackground), in: Circle())
                    .cardStyle(in: Circle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Text("Send photo"))

            TextField("Type a message", text: $draft, axis: .vertical)
                .font(.subheadline)
                .lineLimit(1...4)
                .focused($focused)
                .padding(.horizontal, 16)
                .padding(.vertical, 13)
                .background(Color(.systemBackground), in: RoundedRectangle(cornerRadius: 23, style: .continuous))
                .cardStyle(in: RoundedRectangle(cornerRadius: 23, style: .continuous))

            Button(action: send) {
                IconlyImage(.send, style: .bold, size: 20)
                    .foregroundStyle(.white)
                    .frame(width: 46, height: 46)
                    .background(trimmedDraft.isEmpty ? Color(.systemGray3) : Theme.green, in: Circle())
            }
            .buttonStyle(.plain)
            .disabled(trimmedDraft.isEmpty)
            .accessibilityLabel(Text("Send"))
        }
        .padding(.horizontal, 16)
        .padding(.top, 8)
        .padding(.bottom, 8)
        .background(Color(.systemGroupedBackground).opacity(0.96))
    }

    private func send() {
        guard !trimmedDraft.isEmpty else { return }
        withAnimation(.snappy) {
            messages.append(ChatMessage(fromVet: false, text: trimmedDraft, date: .now))
        }
        draft = ""
    }

    private func sendPhoto() {
        guard let photoItem else { return }
        Task {
            guard let data = try? await photoItem.loadTransferable(type: Data.self),
                  let jpeg = UIImage(data: data)?.downscaledJPEG(maxSide: 800) else { return }
            withAnimation(.snappy) {
                messages.append(ChatMessage(fromVet: false, photo: jpeg, date: .now))
            }
            self.photoItem = nil
        }
    }
}

#Preview {
    NavigationStack { VetChatView(vet: "Dr. Ana Reyes", petName: "Milo") }
}
