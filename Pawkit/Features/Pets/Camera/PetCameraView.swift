import AVFoundation
import PhotosUI
import SwiftUI

/// Visor de cámara para fotos y videos de la mascota: marco para encuadrar, consejo,
/// disparador, modo video, flash, cambio de cámara y galería. Después de tomarla, "Usar" o
/// "Repetir".
struct PetCameraView: View {
    /// Cuántas fotos o videos se pueden agregar todavía (máximo 10 por mascota).
    var remaining = PetMedia.maxCount
    var onMedia: ([PetMedia]) -> Void

    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @State private var camera = PetCamera()
    @State private var libraryItems: [PhotosPickerItem] = []
    @State private var flash = false
    @State private var importing = false

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            if let captured = camera.captured {
                // En un overlay: una foto que rellena no debe ensanchar la pantalla.
                Color.clear
                    .overlay {
                        if let image = UIImage(data: captured.image) {
                            Image(uiImage: image).resizable().scaledToFill()
                        }
                    }
                    .clipped()
                    .ignoresSafeArea()
                    .allowsHitTesting(false)
                    .overlay {
                        if captured.kind == .video {
                            Image(systemName: "play.fill")
                                .font(.title)
                                .foregroundStyle(.white)
                                .frame(width: 64, height: 64)
                                .background(.black.opacity(0.4), in: Circle())
                        }
                    }
            } else {
                switch camera.status {
                case .ready:
                    CameraPreview(session: camera.session)
                        .ignoresSafeArea()
                case .denied:
                    message("Camera access is off", detail: "Allow Pawkit to use the camera in Settings.",
                            action: ("Open Settings", { openSettings() }))
                case .unavailable:
                    message("Camera not available", detail: "You can still choose photos and videos from your library.")
                case .unknown:
                    EmptyView()
                }
            }

            // Destello al disparar.
            Color.white
                .opacity(flash ? 0.7 : 0)
                .ignoresSafeArea()
                .allowsHitTesting(false)

            VStack(spacing: 0) {
                topBar
                Spacer()
                if camera.captured == nil {
                    // El marco y el consejo solo tienen sentido con la cámara funcionando.
                    if camera.status == .ready {
                        frameGuide
                        Spacer()
                        hint
                            .padding(.bottom, 22)
                    }
                    controls
                } else {
                    reviewControls
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 12)

            if importing {
                ProgressView().tint(.white).controlSize(.large)
            }
        }
        .toolbar(.hidden, for: .navigationBar)
        .preferredColorScheme(.dark)
        .task { await camera.start() }
        .onDisappear { camera.stop() }
        .onChange(of: libraryItems) { loadFromLibrary() }
    }

    // MARK: - Partes

    private func glassButton(_ symbol: String, label: LocalizedStringKey, enabled: Bool = true,
                             action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.headline)
                .foregroundStyle(.white)
                .frame(width: 48, height: 48)
                .glassBackground(in: Circle())
        }
        .buttonStyle(.plain)
        .disabled(!enabled)
        .opacity(enabled ? 1 : 0.4)
        .accessibilityLabel(Text(label))
    }

    private var topBar: some View {
        HStack {
            glassButton("chevron.left", label: "Back") { dismiss() }
            Spacer()
            // Siempre visible; desactivado si la cámara no tiene flash (frontal, simulador).
            if camera.captured == nil {
                glassButton(camera.flashOn ? "bolt.fill" : "bolt.slash", label: "Flash", enabled: camera.hasFlash) {
                    camera.flashOn.toggle()
                }
            }
        }
        .overlay {
            TimelineView(.periodic(from: .now, by: 1)) { _ in
                Text(title)
                    .font(.headline)
                    .foregroundStyle(.white)
            }
        }
        .padding(.top, 4)
    }

    private var title: LocalizedStringKey {
        if camera.captured != nil { return "Looks good?" }
        if camera.isRecording, let start = camera.recordingStart {
            let seconds = Int(Date.now.timeIntervalSince(start))
            return "Recording \(seconds / 60):\(String(format: "%02d", seconds % 60))"
        }
        return camera.mode == .photo ? "Pet photo" : "Pet video"
    }

    /// Esquinas suaves para encuadrar a la mascota.
    private var frameGuide: some View {
        RoundedRectangle(cornerRadius: 24, style: .continuous)
            .fill(.white.opacity(0.05))
            .overlay {
                CornerBrackets()
                    .stroke(.white.opacity(0.85), style: StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round))
            }
            .aspectRatio(4 / 5, contentMode: .fit)
            .padding(.horizontal, 12)
            .allowsHitTesting(false)
    }

    private var hint: some View {
        Label {
            Text("Center your pet in the frame. Hold steady.")
        } icon: {
            Image(systemName: "lightbulb.max")
        }
        .font(.footnote)
        .foregroundStyle(.white)
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .glassBackground(in: Capsule())
    }

    private var controls: some View {
        let ready = camera.status == .ready
        return HStack(alignment: .bottom) {
            VStack(spacing: 14) {
                glassButton("arrow.triangle.2.circlepath.camera", label: "Switch camera",
                            enabled: ready && !camera.isRecording) {
                    camera.flip()
                }
                glassButton(camera.mode == .photo ? "video" : "camera", label: camera.mode == .photo ? "Video" : "Photo",
                            enabled: ready && !camera.isRecording) {
                    withAnimation(.snappy) { camera.mode = camera.mode == .photo ? .video : .photo }
                }
            }
            Spacer()
            shutter
                .disabled(!ready)
                .opacity(ready ? 1 : 0.4)
            Spacer()
            PhotosPicker(selection: $libraryItems, maxSelectionCount: remaining,
                         matching: .any(of: [.images, .videos])) {
                Image(systemName: "photo")
                    .font(.headline)
                    .foregroundStyle(.white)
                    .frame(width: 48, height: 48)
                    .glassBackground(in: Circle())
            }
            .buttonStyle(.plain)
            .disabled(camera.isRecording)
            .accessibilityLabel(Text("Choose from library"))
        }
        .padding(.horizontal, 8)
    }

    /// Blanco para foto; rojo para video (cuadrado mientras graba).
    private var shutter: some View {
        Button {
            if camera.mode == .photo {
                shoot()
            } else {
                Task { await camera.toggleRecording() }
            }
        } label: {
            ZStack {
                Circle()
                    .strokeBorder(.white.opacity(0.7), lineWidth: 3)
                    .frame(width: 84, height: 84)
                if camera.mode == .photo {
                    Circle().fill(.white).frame(width: 70, height: 70)
                } else {
                    RoundedRectangle(cornerRadius: camera.isRecording ? 8 : 35, style: .continuous)
                        .fill(.red)
                        .frame(width: camera.isRecording ? 34 : 70, height: camera.isRecording ? 34 : 70)
                }
            }
            .animation(.snappy, value: camera.isRecording)
            .animation(.snappy, value: camera.mode)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(camera.mode == .photo ? "Take photo" : (camera.isRecording ? "Stop recording" : "Record video")))
    }

    private var reviewControls: some View {
        HStack(spacing: 12) {
            Button {
                camera.captured?.deleteFile()
                withAnimation(.snappy) { camera.captured = nil }
            } label: {
                Text("Retake")
                    .font(.headline)
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity, minHeight: 50)
                    .glassBackground(in: Capsule())
            }
            .buttonStyle(.plain)
            Button {
                if let captured = camera.captured { finish(with: [captured]) }
            } label: {
                Text(camera.captured?.kind == .video ? "Use video" : "Use photo")
                    .font(.headline)
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity, minHeight: 50)
                    .background(Theme.green, in: Capsule())
            }
            .buttonStyle(.plain)
        }
    }

    /// Aviso centrado en la pantalla (sin permiso o sin cámara).
    private func message(_ title: LocalizedStringKey, detail: LocalizedStringKey,
                         action: (LocalizedStringKey, () -> Void)? = nil) -> some View {
        VStack(spacing: 10) {
            Image(systemName: "camera")
                .font(.system(size: 34))
            Text(title).font(.headline)
            Text(detail)
                .font(.subheadline)
                .foregroundStyle(.white.opacity(0.7))
                .multilineTextAlignment(.center)
            if let action {
                Button(action.0, action: action.1)
                    .font(.subheadline.weight(.semibold))
                    .padding(.top, 6)
            }
        }
        .foregroundStyle(.white)
        .padding(32)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    // MARK: - Acciones

    private func shoot() {
        withAnimation(.easeOut(duration: 0.08)) { flash = true }
        withAnimation(.easeIn(duration: 0.25).delay(0.08)) { flash = false }
        camera.capture()
    }

    private func loadFromLibrary() {
        let items = libraryItems
        guard !items.isEmpty else { return }
        importing = true
        Task {
            var media: [PetMedia] = []
            for item in items {
                if item.supportedContentTypes.contains(where: { $0.conforms(to: .movie) }) {
                    if let movie = try? await item.loadTransferable(type: PickedMovie.self),
                       let video = await PetMedia.video(from: movie.url) {
                        media.append(video)
                    }
                } else if let data = try? await item.loadTransferable(type: Data.self),
                          let jpeg = UIImage(data: data)?.downscaledJPEG() {
                    media.append(.photo(jpeg))
                }
            }
            importing = false
            libraryItems = []
            if !media.isEmpty { finish(with: media) }
        }
    }

    private func finish(with media: [PetMedia]) {
        onMedia(media)
        dismiss()
    }

    private func openSettings() {
        if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
    }
}

/// Las cuatro esquinas del marco, con la curva redondeada como la del recuadro.
private struct CornerBrackets: Shape {
    var length: CGFloat = 34
    var radius: CGFloat = 22

    func path(in rect: CGRect) -> Path {
        var path = Path()
        // Arriba a la izquierda
        path.move(to: CGPoint(x: rect.minX, y: rect.minY + length))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.minY + radius))
        path.addQuadCurve(to: CGPoint(x: rect.minX + radius, y: rect.minY), control: CGPoint(x: rect.minX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.minX + length, y: rect.minY))
        // Arriba a la derecha
        path.move(to: CGPoint(x: rect.maxX - length, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX - radius, y: rect.minY))
        path.addQuadCurve(to: CGPoint(x: rect.maxX, y: rect.minY + radius), control: CGPoint(x: rect.maxX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY + length))
        // Abajo a la derecha
        path.move(to: CGPoint(x: rect.maxX, y: rect.maxY - length))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY - radius))
        path.addQuadCurve(to: CGPoint(x: rect.maxX - radius, y: rect.maxY), control: CGPoint(x: rect.maxX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.maxX - length, y: rect.maxY))
        // Abajo a la izquierda
        path.move(to: CGPoint(x: rect.minX + length, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.minX + radius, y: rect.maxY))
        path.addQuadCurve(to: CGPoint(x: rect.minX, y: rect.maxY - radius), control: CGPoint(x: rect.minX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY - length))
        return path
    }
}

/// Vista previa en vivo de la cámara.
private struct CameraPreview: UIViewRepresentable {
    let session: AVCaptureSession

    func makeUIView(context: Context) -> PreviewView {
        let view = PreviewView()
        view.previewLayer.session = session
        view.previewLayer.videoGravity = .resizeAspectFill
        return view
    }

    func updateUIView(_ uiView: PreviewView, context: Context) {}

    final class PreviewView: UIView {
        override class var layerClass: AnyClass { AVCaptureVideoPreviewLayer.self }
        var previewLayer: AVCaptureVideoPreviewLayer { layer as! AVCaptureVideoPreviewLayer }
    }
}

#Preview {
    PetCameraView { _ in }
}
