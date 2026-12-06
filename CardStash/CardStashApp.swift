import SwiftUI

@main
struct CardStashApp: App {
    @State private var store = CollectionStore()

    var body: some Scene {
        WindowGroup {
            CollectionView()
                .environment(store)
        }
    }
}
