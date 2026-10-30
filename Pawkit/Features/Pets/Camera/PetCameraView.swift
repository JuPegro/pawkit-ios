import AVFoundation
import PhotosUI
import SwiftUI

/// Visor de cámara para la foto de la mascota: marco para encuadrar, consejo, disparador, cambio
/// de cámara y galería. Después de tomarla, "Usar foto" o "Repetir".
struct PetCameraView: View {
    /// Recibe la foto ya reducida (JPEG).
    var onPhoto: (Data) -> Void

    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @State private var camera = PetCamera()
    @State private var libraryItem: PhotosPickerItem?
    @State private var flash = false

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            if let captured = camera.captured {
                // En un overlay: una foto que rellena no debe ensanchar la pantalla.
                Color.clear
                    .overlay {
                        Image(uiImage: captured)
                            .resizable()
                            .scaledToFill()
                    }
                    .clipped()
                    .ignoresSafeArea()
                    .allowsHitTesting(false)
            } else {
                switch camera.status {
                case .ready:
                    CameraPreview(session: camera.session)
                        .ignoresSafeArea()
                case .denied:
                    message("Camera access is off", detail: "Allow Pawkit to use the camera in Settings.",
                            action: ("Open Settings", { openSettings() }))
                case .unavailable:
                    message("Camera not available", detail: "You can still choose a photo from your library.")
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
                    frameGuide
                    Spacer()
                    hint
                        .padding(.bottom, 22)
                    controls
                } else {
                    reviewControls
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 12)
        }
        .toolbar(.hidden, for: .navigationBar)
        .statusBarHidden(false)
        .preferredColorScheme(.dark)
        .task { await camera.start() }
        .onDisappear { camera.stop() }
        .onChange(of: libraryItem) { loadFromLibrary() }
    }

    // MARK: - Partes

    private func glassButton(_ symbol: String, label: LocalizedStringKey, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.headline)
                .foregroundStyle(.white)
                .frame(width: 48, height: 48)
                .glassBackground(in: Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(label))
    }

    private var topBar: some View {
        HStack {
            glassButton("chevron.left", label: "Back") { dismiss() }
            Spacer()
            Text(camera.captured == nil ? "Pet photo" : "Looks good?")
                .font(.headline)
                .foregroundStyle(.white)
            Spacer()
            if camera.captured == nil, camera.hasFlash {
                glassButton(camera.flashOn ? "bolt.fill" : "bolt.slash", label: "Flash") {
                    camera.flashOn.toggle()
                }
            } else {
                Color.clear.frame(width: 48, height: 48)
            }
        }
        .padding(.top, 4)
    }

    /// Esquinas para encuadrar a la mascota.
    private var frameGuide: some View {
        RoundedRectangle(cornerRadius: 24, style: .continuous)
            .fill(.white.opacity(0.06))
            .overlay { CornerBrackets().stroke(.white, style: StrokeStyle(lineWidth: 3, lineCap: .round)) }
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
        HStack {
            glassButton("arrow.triangle.2.circlepath.camera", label: "Switch camera") { camera.flip() }
                .disabled(camera.status != .ready)
                .opacity(camera.status == .ready ? 1 : 0.4)
            Spacer()
            Button(action: shoot) {
                Circle()
                    .fill(.white)
                    .frame(width: 74, height: 74)
                    .padding(5)
                    .overlay(Circle().strokeBorder(.white.opacity(0.6), lineWidth: 3))
            }
            .buttonStyle(.plain)
            .disabled(camera.status != .ready)
            .opacity(camera.status == .ready ? 1 : 0.4)
            .accessibilityLabel(Text("Take photo"))
            Spacer()
            PhotosPicker(selection: $libraryItem, matching: .images) {
                Image(systemName: "photo")
                    .font(.headline)
                    .foregroundStyle(.white)
                    .frame(width: 48, height: 48)
                    .glassBackground(in: Circle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Text("Choose from library"))
        }
        .padding(.horizontal, 8)
    }

    private var reviewControls: some View {
        HStack(spacing: 12) {
            Button { withAnimation(.snappy) { camera.captured = nil } } label: {
                Text("Retake")
                    .font(.headline)
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity, minHeight: 50)
                    .glassBackground(in: Capsule())
            }
            .buttonStyle(.plain)
            Button {
                if let data = camera.captured?.downscaledJPEG() { finish(with: data) }
            } label: {
                Text("Use photo")
                    .font(.headline)
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity, minHeight: 50)
                    .background(Theme.green, in: Capsule())
            }
            .buttonStyle(.plain)
        }
    }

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
    }

    // MARK: - Acciones

    private func shoot() {
        withAnimation(.easeOut(duration: 0.08)) { flash = true }
        withAnimation(.easeIn(duration: 0.25).delay(0.08)) { flash = false }
        camera.capture()
    }

    private func loadFromLibrary() {
        guard let libraryItem else { return }
        Task {
            guard let data = try? await libraryItem.loadTransferable(type: Data.self),
                  let jpeg = UIImage(data: data)?.downscaledJPEG() else { return }
            finish(with: jpeg)
        }
    }

    private func finish(with data: Data) {
        onPhoto(data)
        dismiss()
    }

    private func openSettings() {
        if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
    }
}

/// Las cuatro esquinas del marco, como en un visor.
private struct CornerBrackets: Shape {
    var length: CGFloat = 28

    func path(in rect: CGRect) -> Path {
        var path = Path()
        let corners: [(CGPoint, CGFloat, CGFloat)] = [
            (CGPoint(x: rect.minX, y: rect.minY), 1, 1), (CGPoint(x: rect.maxX, y: rect.minY), -1, 1),
            (CGPoint(x: rect.minX, y: rect.maxY), 1, -1), (CGPoint(x: rect.maxX, y: rect.maxY), -1, -1),
        ]
        for (point, dx, dy) in corners {
            path.move(to: CGPoint(x: point.x, y: point.y + dy * length))
            path.addLine(to: point)
            path.addLine(to: CGPoint(x: point.x + dx * length, y: point.y))
        }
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
