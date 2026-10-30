import AVFoundation
import Observation
import UIKit

/// Cámara para fotos de mascotas: pide permiso, maneja la sesión, el flash, el cambio de
/// cámara y la captura.
@MainActor
@Observable
final class PetCamera: NSObject {
    enum Status { case unknown, ready, denied, unavailable }

    private(set) var status = Status.unknown
    private(set) var position = AVCaptureDevice.Position.back
    var flashOn = false
    /// Última foto tomada, a la espera de "Usar foto" o "Repetir".
    var captured: UIImage?

    let session = AVCaptureSession()
    private let output = AVCapturePhotoOutput()
    private let queue = DispatchQueue(label: "pawkit.camera")
    private var input: AVCaptureDeviceInput?

    var hasFlash: Bool { input?.device.hasFlash ?? false }

    /// Pide permiso la primera vez y arranca la sesión.
    func start() async {
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized: break
        case .notDetermined:
            guard await AVCaptureDevice.requestAccess(for: .video) else { status = .denied; return }
        default:
            status = .denied
            return
        }
        guard configure(position: position) else { status = .unavailable; return }
        status = .ready
        let session = session
        queue.async { session.startRunning() }
    }

    func stop() {
        let session = session
        queue.async { session.stopRunning() }
    }

    func flip() {
        let next: AVCaptureDevice.Position = position == .back ? .front : .back
        if configure(position: next) { position = next }
    }

    func capture() {
        let settings = AVCapturePhotoSettings()
        if hasFlash, output.supportedFlashModes.contains(.on) {
            settings.flashMode = flashOn ? .on : .off
        }
        output.capturePhoto(with: settings, delegate: self)
    }

    @discardableResult
    private func configure(position: AVCaptureDevice.Position) -> Bool {
        guard let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: position),
              let newInput = try? AVCaptureDeviceInput(device: device) else { return false }
        session.beginConfiguration()
        defer { session.commitConfiguration() }
        session.sessionPreset = .photo
        if let input { session.removeInput(input) }
        guard session.canAddInput(newInput) else {
            if let input { session.addInput(input) }
            return false
        }
        session.addInput(newInput)
        input = newInput
        if !session.outputs.contains(output), session.canAddOutput(output) {
            session.addOutput(output)
        }
        return true
    }
}

extension PetCamera: AVCapturePhotoCaptureDelegate {
    nonisolated func photoOutput(_ output: AVCapturePhotoOutput, didFinishProcessingPhoto photo: AVCapturePhoto,
                                 error: Error?) {
        guard error == nil, let data = photo.fileDataRepresentation(), let image = UIImage(data: data) else { return }
        Task { @MainActor in self.captured = image }
    }
}
