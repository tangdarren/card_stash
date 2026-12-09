import SwiftUI

struct CardDetailView: View {
    @Environment(CollectionStore.self) private var store

    let cardID: UUID

    @State private var image: UIImage?
    @State private var isShowingFullPhoto = false
    @State private var isShowingEdit = false

    private var card: StoredCard? {
        store.cards.first { $0.id == cardID }
    }

    var body: some View {
        VStack(spacing: 0) {
            stage
                .frame(maxWidth: .infinity, maxHeight: .infinity)

            if let card {
                details(for: card)
                    .padding(.horizontal, 24)
                    .padding(.top, 4)
                    .padding(.bottom, 12)
            }
        }
        .background(Color.stashCharcoal.ignoresSafeArea())
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(Color.stashCharcoal, for: .navigationBar)
        .toolbarBackground(.visible, for: .navigationBar)
        .toolbarColorScheme(.dark, for: .navigationBar)
        .tint(.white)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Edit") {
                    isShowingEdit = true
                }
                .disabled(card == nil)
            }
        }
        .task(id: card?.imageFilename) {
            // Full-resolution file, never the list thumbnail.
            image = await store.files.loadImage(filename: card?.imageFilename, kind: .full)
        }
        .fullScreenCover(isPresented: $isShowingFullPhoto) {
            if let image {
                FullScreenPhotoView(image: image)
            }
        }
        .sheet(isPresented: $isShowingEdit) {
            if let card {
                EditCardView(card: card)
            }
        }
    }

    @ViewBuilder
    private var stage: some View {
        if let image {
            CardStage(image: image)
                .contentShape(Rectangle())
                .onTapGesture {
                    isShowingFullPhoto = true
                }
                .accessibilityAddTraits(.isButton)
                .accessibilityLabel("Photo of \(card?.name ?? "card")")
                .accessibilityHint("Shows the photo full screen")
        } else if card?.imageFilename == nil {
            Text("No photo")
                .font(.body)
                .foregroundStyle(Color.white.opacity(0.45))
        } else {
            ProgressView()
                .tint(.white)
        }
    }

    private func details(for card: StoredCard) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(card.name)
                .font(.title2.weight(.semibold))
                .foregroundStyle(.white)
                .fixedSize(horizontal: false, vertical: true)

            if !card.setName.isEmpty {
                Text(card.setName)
                    .font(.body)
                    .foregroundStyle(Color.white.opacity(0.74))
                    .fixedSize(horizontal: false, vertical: true)
            }

            HStack(alignment: .firstTextBaseline) {
                if !card.collectorNumber.isEmpty {
                    Text(card.collectorNumber)
                }
                Spacer(minLength: 12)
                Text("×\(card.quantity)")
                    .monospacedDigit()
            }
            .font(.subheadline)
            .foregroundStyle(Color.white.opacity(0.58))

            if image != nil {
                Text("Tap the photo to enlarge")
                    .font(.footnote)
                    .foregroundStyle(Color.white.opacity(0.38))
                    .padding(.top, 4)
                    .accessibilityHidden(true)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// The card photo, fitted with room for a glow and shadow that never touch the pixels.
private struct CardStage: View {
    let image: UIImage

    var body: some View {
        GeometryReader { geo in
            let horizontalInset: CGFloat = 32
            let topInset: CGFloat = 20
            let bottomInset: CGFloat = 48
            let available = CGSize(
                width: max(geo.size.width - horizontalInset * 2, 0),
                height: max(geo.size.height - topInset - bottomInset, 0)
            )
            let size = fittedCardSize(imageSize: image.size, maxSize: available)

            ZStack {
                Image(uiImage: image)
                    .resizable()
                    .interpolation(.high)
                    .scaledToFit()
                    .frame(width: size.width, height: size.height)
                    .scaleEffect(1.04)
                    .blur(radius: 34)
                    .opacity(0.72)
                    .accessibilityHidden(true)

                RoundedRectangle(cornerRadius: 3, style: .continuous)
                    .fill(Color.black.opacity(0.55))
                    .frame(width: size.width, height: size.height)
                    .blur(radius: 18)
                    .offset(y: 14)
                    .accessibilityHidden(true)

                Image(uiImage: image)
                    .resizable()
                    .interpolation(.high)
                    .scaledToFit()
                    .frame(width: size.width, height: size.height)
            }
            .frame(width: size.width, height: size.height)
            .position(x: geo.size.width / 2, y: topInset + available.height / 2)
        }
        .clipped()
    }
}
