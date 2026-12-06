import Foundation
import UIKit

@MainActor
@Observable
final class CollectionStore {
    private(set) var cards: [StoredCard] = []

    let files: PhotoFiles
    private let indexURL: URL

    init() {
        let root = FileManager.default
            .urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("CardStash", isDirectory: true)
        files = PhotoFiles(root: root)
        indexURL = root.appendingPathComponent("cards.json")
        files.prepareDirectories()
        load()
    }

    /// Saves the card and, when present, the original photo bytes plus a list thumbnail.
    /// The new card is inserted at the top before this returns.
    @discardableResult
    func add(
        name: String,
        setName: String,
        collectorNumber: String,
        quantity: Int,
        photoData: Data?
    ) throws -> UUID {
        let id = UUID()
        var imageFilename: String?
        var thumbnailFilename: String?

        if let photoData {
            guard let image = UIImage(data: photoData) else {
                throw StoreError.unreadablePhoto
            }
            let fullName = "\(id.uuidString).photo"
            let thumbName = "\(id.uuidString).jpg"
            do {
                try photoData.write(to: files.url(.full, fullName), options: .atomic)
                guard let thumbnail = ImageEncoding.thumbnailJPEG(from: image, maxPixel: 360) else {
                    throw StoreError.encodeFailed
                }
                try thumbnail.write(to: files.url(.thumbnail, thumbName), options: .atomic)
                imageFilename = fullName
                thumbnailFilename = thumbName
            } catch {
                cleanupFiles(imageFilename: fullName, thumbnailFilename: thumbName)
                throw StoreError.encodeFailed
            }
        }

        let card = StoredCard(
            id: id,
            name: name,
            setName: setName,
            collectorNumber: collectorNumber,
            quantity: quantity,
            createdAt: Date(),
            imageFilename: imageFilename,
            thumbnailFilename: thumbnailFilename
        )
        cards.insert(card, at: 0)

        do {
            try persist()
        } catch {
            cards.removeAll { $0.id == id }
            cleanupFiles(imageFilename: imageFilename, thumbnailFilename: thumbnailFilename)
            throw StoreError.encodeFailed
        }
        return id
    }

    /// Removes the cards at these positions, then deletes their photo files.
    func delete(at offsets: IndexSet) throws {
        let snapshot = cards
        let removed = offsets.map { cards[$0] }
        cards.remove(atOffsets: offsets)
        do {
            try persist()
        } catch {
            cards = snapshot
            throw StoreError.encodeFailed
        }
        for card in removed {
            cleanupFiles(imageFilename: card.imageFilename, thumbnailFilename: card.thumbnailFilename)
        }
    }

    private func load() {
        guard FileManager.default.fileExists(atPath: indexURL.path) else { return }
        do {
            let data = try Data(contentsOf: indexURL)
            let decoder = JSONDecoder()
            decoder.dateDecodingStrategy = .iso8601
            let decoded = try decoder.decode([StoredCard].self, from: data)
            cards = decoded.sorted { $0.createdAt > $1.createdAt }
        } catch {
            cards = []
        }
    }

    private func persist() throws {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        let data = try encoder.encode(cards)
        try data.write(to: indexURL, options: .atomic)
    }

    private func cleanupFiles(imageFilename: String?, thumbnailFilename: String?) {
        let fileManager = FileManager.default
        if let imageFilename {
            try? fileManager.removeItem(at: files.url(.full, imageFilename))
        }
        if let thumbnailFilename {
            try? fileManager.removeItem(at: files.url(.thumbnail, thumbnailFilename))
        }
    }
}

enum StoreError: LocalizedError {
    case unreadablePhoto
    case encodeFailed

    var errorDescription: String? {
        switch self {
        case .unreadablePhoto:
            "That photo couldn't be read. Choose a different one."
        case .encodeFailed:
            "The card couldn't be saved."
        }
    }
}
