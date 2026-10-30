import AVFoundation
import Observation
import UIKit

/// Cámara para fotos y videos de mascotas: pide permisos, maneja la sesión, el flash, el cambio
/// de cámara, la captura y la grabación.
@MainActor
@Observable
final class PetCamera: NSObject {
    enum Status { case unknown, ready, denied, unavailable }
    enum Mode { case photo, video }

    private(set) var status = Status.unknown
    private(set) var position = AVCaptureDevice.Position.back
    var mode = Mode.photo
    var flashOn = false
    private(set) var isRecording = false
    private(set) var recordingStart: Date?
    /// Lo último que se tomó, a la espera de "Usar" o "Repetir".
    var captured: PetMedia?

    /// Duración máxima de un video.
    static let maxVideoSeconds: Double = 60

    let session = AVCaptureSession()
    private let photoOutput = AVCapturePhotoOutput()
    private let movieOutput = AVCaptureMovieFileOutput()
    private let queue = DispatchQueue(label: "pawkit.camera")
    private var input: AVCaptureDeviceInput?

    var hasFlash: Bool { input?.device.hasFlash ?? false }

    /// Pide permiso de cámara la primera vez y arranca la sesión.
    func start() async {
        let status = AVCaptureDevice.authorizationStatus(for: .video)
        let granted = status == .notDetermined ? await AVCaptureDevice.requestAccess(for: .video) : status == .authorized
        guard granted else { self.status = .denied; return }
        guard configure(position: position) else { self.status = .unavailable; return }
        self.status = .ready
        let session = session
        queue.async { session.startRunning() }
    }

    func stop() {
        if isRecording { movieOutput.stopRecording() }
        let session = session
        queue.async { session.stopRunning() }
    }

    func flip() {
        let next: AVCaptureDevice.Position = position == .back ? .front : .back
        if configure(position: next) { position = next }
    }

    func capture() {
        let settings = AVCapturePhotoSettings()
        if hasFlash, photoOutput.supportedFlashModes.contains(.on) {
            settings.flashMode = flashOn ? .on : .off
        }
        photoOutput.capturePhoto(with: settings, delegate: self)
    }

    /// Empieza o termina la grabación. El micrófono se pide la primera vez que se graba.
    func toggleRecording() async {
        if isRecording {
            movieOutput.stopRecording()
            return
        }
        if AVCaptureDevice.authorizationStatus(for: .audio) == .notDetermined {
            _ = await AVCaptureDevice.requestAccess(for: .audio)
        }
        addMicrophoneIfAllowed()
        setTorch(flashOn)
        let url = URL.temporaryDirectory.appending(path: "\(UUID().uuidString).mov")
        movieOutput.maxRecordedDuration = CMTime(seconds: Self.maxVideoSeconds, preferredTimescale: 600)
        movieOutput.startRecording(to: url, recordingDelegate: self)
        isRecording = true
        recordingStart = .now
    }

    private func setTorch(_ on: Bool) {
        guard let device = input?.device, device.hasTorch, (try? device.lockForConfiguration()) != nil else { return }
        device.torchMode = on ? .on : .off
        device.unlockForConfiguration()
    }

    private func addMicrophoneIfAllowed() {
        guard AVCaptureDevice.authorizationStatus(for: .audio) == .authorized,
              !session.inputs.contains(where: { ($0 as? AVCaptureDeviceInput)?.device.hasMediaType(.audio) == true }),
              let mic = AVCaptureDevice.default(for: .audio),
              let micInput = try? AVCaptureDeviceInput(device: mic) else { return }
        session.beginConfiguration()
        if session.canAddInput(micInput) { session.addInput(micInput) }
        session.commitConfiguration()
    }

    @discardableResult
    private func configure(position: AVCaptureDevice.Position) -> Bool {
        guard let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: position),
              let newInput = try? AVCaptureDeviceInput(device: device) else { return false }
        session.beginConfiguration()
        defer { session.commitConfiguration() }
        session.sessionPreset = .high
        if let input { session.removeInput(input) }
        guard session.canAddInput(newInput) else {
            if let input { session.addInput(input) }
            return false
        }
        session.addInput(newInput)
        input = newInput
        for output in [photoOutput, movieOutput] as [AVCaptureOutput]
        where !session.outputs.contains(output) && session.canAddOutput(output) {
            session.addOutput(output)
        }
        return true
    }

    private func finishRecording(at url: URL?) async {
        isRecording = false
        recordingStart = nil
        setTorch(false)
        guard let url, let video = await PetMedia.video(from: url) else { return }
        captured = video
    }
}

extension PetCamera: AVCapturePhotoCaptureDelegate {
    nonisolated func photoOutput(_ output: AVCapturePhotoOutput, didFinishProcessingPhoto photo: AVCapturePhoto,
                                 error: Error?) {
        guard error == nil, let data = photo.fileDataRepresentation(),
              let jpeg = UIImage(data: data)?.downscaledJPEG() else { return }
        Task { @MainActor in self.captured = .photo(jpeg) }
    }
}

extension PetCamera: AVCaptureFileOutputRecordingDelegate {
    nonisolated func fileOutput(_ output: AVCaptureFileOutput, didFinishRecordingTo outputFileURL: URL,
                                from connections: [AVCaptureConnection], error: Error?) {
        // Llegar al máximo de duración también termina con "error", pero el video sirve.
        Task { @MainActor in await self.finishRecording(at: outputFileURL) }
    }
}
