import AVFoundation
import CoreTransferable
import UIKit
import UniformTypeIdentifiers

/// Foto o video de una mascota. `image` es la foto (JPEG reducido) o la portada del video; el
/// video se guarda como archivo en la carpeta de la app.
struct PetMedia: Codable, Hashable, Identifiable {
    enum Kind: String, Codable { case photo, video }

    var id = UUID()
    let kind: Kind
    let image: Data
    /// Nombre del archivo del video dentro de `PetMedia.folder`.
    var videoFile: String?

    static let maxCount = 10

    static func photo(_ data: Data) -> PetMedia {
        PetMedia(kind: .photo, image: data)
    }

    var videoURL: URL? {
        videoFile.map { Self.folder.appending(path: $0) }
    }

    /// Carpeta donde se guardan los videos de las mascotas.
    static var folder: URL {
        let url = URL.documentsDirectory.appending(path: "PetVideos", directoryHint: .isDirectory)
        try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }

    /// Mueve un video a la carpeta de la app y le saca la portada.
    static func video(from url: URL) async -> PetMedia? {
        let name = "\(UUID().uuidString).\(url.pathExtension.isEmpty ? "mov" : url.pathExtension)"
        let destination = folder.appending(path: name)
        do {
            try FileManager.default.moveItem(at: url, to: destination)
        } catch {
            guard (try? FileManager.default.copyItem(at: url, to: destination)) != nil else { return nil }
        }
        guard let poster = await poster(for: destination) else { return nil }
        return PetMedia(kind: .video, image: poster, videoFile: name)
    }

    /// Borra el archivo del video, si lo hay (al quitarlo antes de guardar).
    func deleteFile() {
        if let videoURL { try? FileManager.default.removeItem(at: videoURL) }
    }

    private static func poster(for url: URL) async -> Data? {
        let generator = AVAssetImageGenerator(asset: AVURLAsset(url: url))
        generator.appliesPreferredTrackTransform = true
        guard let frame = try? await generator.image(at: .zero).image else { return nil }
        return UIImage(cgImage: frame).downscaledJPEG()
    }
}

/// Video elegido de la galería: se copia a un archivo temporal propio.
struct PickedMovie: Transferable {
    let url: URL

    static var transferRepresentation: some TransferRepresentation {
        FileRepresentation(contentType: .movie) { movie in
            SentTransferredFile(movie.url)
        } importing: { received in
            let copy = URL.temporaryDirectory.appending(path: "\(UUID().uuidString).\(received.file.pathExtension)")
            try FileManager.default.copyItem(at: received.file, to: copy)
            return PickedMovie(url: copy)
        }
    }
}
