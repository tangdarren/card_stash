import UIKit

/// On-disk layout for card photos. Full images and list thumbnails live in separate folders
/// so the detail screen never has to open the small file.
struct PhotoFiles: Sendable {
    enum Kind: Sendable {
        case full
        case thumbnail
    }

    let root: URL

    func prepareDirectories() {
        let fileManager = FileManager.default
        try? fileManager.createDirectory(at: root, withIntermediateDirectories: true)
        try? fileManager.createDirectory(at: directory(for: .full), withIntermediateDirectories: true)
        try? fileManager.createDirectory(at: directory(for: .thumbnail), withIntermediateDirectories: true)
    }

    func url(_ kind: Kind, _ filename: String) -> URL {
        directory(for: kind).appendingPathComponent(filename)
    }

    func loadImage(filename: String?, kind: Kind) async -> UIImage? {
        guard let filename else { return nil }
        let url = url(kind, filename)
        let data: Data? = await Task.detached(priority: .userInitiated) {
            try? Data(contentsOf: url)
        }.value
        guard let data else { return nil }
        return UIImage(data: data)
    }

    private func directory(for kind: Kind) -> URL {
        switch kind {
        case .full:
            root.appendingPathComponent("images", isDirectory: true)
        case .thumbnail:
            root.appendingPathComponent("thumbs", isDirectory: true)
        }
    }
}
