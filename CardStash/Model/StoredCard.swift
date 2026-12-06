import Foundation

struct StoredCard: Identifiable, Codable, Equatable, Hashable {
    var id: UUID
    var name: String
    var setName: String
    var collectorNumber: String
    var quantity: Int
    var createdAt: Date
    /// Original photo bytes chosen from the library. Nil when the card was saved without a photo.
    var imageFilename: String?
    /// Downscaled JPEG used only in the collection list.
    var thumbnailFilename: String?
}
