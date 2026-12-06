import UIKit

@MainActor
enum ImageEncoding {
    /// Upright JPEG small enough for a list row, decoded from the original photo.
    static func thumbnailJPEG(from image: UIImage, maxPixel: CGFloat) -> Data? {
        let pixelWidth = image.size.width * image.scale
        let pixelHeight = image.size.height * image.scale
        let longest = max(pixelWidth, pixelHeight)
        guard longest > 0 else { return nil }

        let ratio = min(1, maxPixel / longest)
        let size = CGSize(
            width: max((pixelWidth * ratio).rounded(.down), 1),
            height: max((pixelHeight * ratio).rounded(.down), 1)
        )
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = true
        let renderer = UIGraphicsImageRenderer(size: size, format: format)
        let thumbnail = renderer.image { _ in
            image.draw(in: CGRect(origin: .zero, size: size))
        }
        return thumbnail.jpegData(compressionQuality: 0.82)
    }
}
