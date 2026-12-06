import SwiftUI
import UIKit

struct FullScreenPhotoView: View {
    let image: UIImage
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Spacer()
                Button("Close") {
                    dismiss()
                }
                .font(.body.weight(.semibold))
            }
            .foregroundStyle(.white)
            .padding(.horizontal, 20)
            .padding(.vertical, 8)

            ZoomablePhoto(image: image)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .background(Color.stashBlack.ignoresSafeArea())
        .preferredColorScheme(.dark)
    }
}

private struct ZoomablePhoto: UIViewRepresentable {
    let image: UIImage

    func makeUIView(context: Context) -> ZoomScrollView {
        ZoomScrollView(image: image)
    }

    func updateUIView(_ view: ZoomScrollView, context: Context) {
        view.setImage(image)
    }
}

final class ZoomScrollView: UIScrollView, UIScrollViewDelegate {
    private let imageView = UIImageView()
    private var fittedBounds: CGSize = .zero
    private var isFitting = false

    init(image: UIImage) {
        super.init(frame: .zero)
        imageView.image = image
        imageView.isUserInteractionEnabled = true
        addSubview(imageView)
        delegate = self
        minimumZoomScale = 1
        maximumZoomScale = 5
        bouncesZoom = true
        contentInsetAdjustmentBehavior = .never
        showsHorizontalScrollIndicator = false
        showsVerticalScrollIndicator = false
        backgroundColor = .clear
        decelerationRate = .fast
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func setImage(_ image: UIImage) {
        guard imageView.image !== image else { return }
        imageView.image = image
        fittedBounds = .zero
        setNeedsLayout()
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        guard !isFitting, bounds.width > 1, bounds.height > 1 else { return }
        let resting = zoomScale <= minimumZoomScale + 0.01
        guard resting, bounds.size != fittedBounds else { return }
        isFitting = true
        fittedBounds = bounds.size
        fit()
        isFitting = false
    }

    func viewForZooming(in scrollView: UIScrollView) -> UIView? {
        imageView
    }

    func scrollViewDidZoom(_ scrollView: UIScrollView) {
        centerImage()
    }

    private func fit() {
        guard let image = imageView.image else { return }
        let size = fittedCardSize(imageSize: image.size, maxSize: bounds.size)
        zoomScale = minimumZoomScale
        imageView.frame = CGRect(origin: .zero, size: size)
        contentSize = size
        centerImage()
    }

    private func centerImage() {
        let boundsSize = bounds.size
        var frame = imageView.frame
        frame.origin.x = frame.size.width < boundsSize.width
            ? (boundsSize.width - frame.size.width) / 2
            : 0
        frame.origin.y = frame.size.height < boundsSize.height
            ? (boundsSize.height - frame.size.height) / 2
            : 0
        imageView.frame = frame
    }
}
