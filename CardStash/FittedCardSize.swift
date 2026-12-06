import CoreGraphics

/// Largest size that fits `imageSize` inside `maxSize` without cropping or stretching.
func fittedCardSize(imageSize: CGSize, maxSize: CGSize) -> CGSize {
    guard imageSize.width > 0, imageSize.height > 0,
          maxSize.width > 0, maxSize.height > 0 else {
        return .zero
    }
    let scale = min(maxSize.width / imageSize.width, maxSize.height / imageSize.height)
    return CGSize(width: imageSize.width * scale, height: imageSize.height * scale)
}
