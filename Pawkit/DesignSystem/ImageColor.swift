import CoreImage
import CoreImage.CIFilterBuiltins
import UIKit

extension UIImage {
    /// Color promedio de una franja horizontal de la imagen. `band` va de 0 (arriba) a 1 (abajo).
    func averageColor(in band: ClosedRange<CGFloat>) -> UIColor? {
        guard let cgImage else { return nil }
        let image = CIImage(cgImage: cgImage)
        let extent = image.extent
        // Core Image cuenta desde abajo, así que se invierte la franja.
        let strip = CGRect(x: extent.minX,
                           y: extent.minY + extent.height * (1 - band.upperBound),
                           width: extent.width,
                           height: extent.height * (band.upperBound - band.lowerBound))

        let filter = CIFilter.areaAverage()
        filter.inputImage = image
        filter.extent = strip
        guard let output = filter.outputImage else { return nil }

        var pixel = [UInt8](repeating: 0, count: 4)
        CIContext(options: [.workingColorSpace: NSNull()])
            .render(output, toBitmap: &pixel, rowBytes: 4,
                    bounds: CGRect(x: 0, y: 0, width: 1, height: 1), format: .RGBA8, colorSpace: nil)
        return UIColor(red: CGFloat(pixel[0]) / 255, green: CGFloat(pixel[1]) / 255,
                       blue: CGFloat(pixel[2]) / 255, alpha: 1)
    }
}

extension UIImage {
    /// JPEG reducido para guardar fotos de perfil y de mascotas sin ocupar de más.
    func downscaledJPEG(maxSide: CGFloat = 600, quality: CGFloat = 0.8) -> Data? {
        let scale = min(1, maxSide / max(size.width, size.height))
        let target = CGSize(width: size.width * scale, height: size.height * scale)
        let image = UIGraphicsImageRenderer(size: target).image { _ in draw(in: CGRect(origin: .zero, size: target)) }
        return image.jpegData(compressionQuality: quality)
    }
}
