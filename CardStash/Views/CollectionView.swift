import SwiftUI

struct CollectionView: View {
    @Environment(CollectionStore.self) private var store
    @State private var showingAdd = false
    @State private var pendingScrollID: UUID?
    @State private var deleteError: String?

    var body: some View {
        NavigationStack {
            Group {
                if store.cards.isEmpty {
                    emptyState
                } else {
                    cardList
                }
            }
            .navigationTitle("Collection")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showingAdd = true
                    } label: {
                        Image(systemName: "plus")
                    }
                    .accessibilityLabel("Add card")
                }
            }
            .sheet(isPresented: $showingAdd) {
                AddCardView { newID in
                    pendingScrollID = newID
                }
            }
            .navigationDestination(for: UUID.self) { id in
                if let card = store.cards.first(where: { $0.id == id }) {
                    CardDetailView(card: card)
                }
            }
            .alert("Couldn't delete card", isPresented: deleteErrorIsPresented) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(deleteError ?? "")
            }
        }
    }

    private var deleteErrorIsPresented: Binding<Bool> {
        Binding(
            get: { deleteError != nil },
            set: { isPresented in
                if !isPresented {
                    deleteError = nil
                }
            }
        )
    }

    private var emptyState: some View {
        VStack(spacing: 18) {
            Text("No cards yet")
                .font(.title3.weight(.semibold))
            Button("Add your first card") {
                showingAdd = true
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var cardList: some View {
        ScrollViewReader { proxy in
            List {
                ForEach(store.cards) { card in
                    NavigationLink(value: card.id) {
                        CardRow(card: card, files: store.files)
                    }
                    .id(card.id)
                }
                .onDelete(perform: deleteCards)
            }
            .listStyle(.plain)
            .onChange(of: pendingScrollID) { _, id in
                guard let id else { return }
                DispatchQueue.main.async {
                    withAnimation {
                        proxy.scrollTo(id, anchor: .top)
                    }
                    pendingScrollID = nil
                }
            }
        }
    }

    private func deleteCards(at offsets: IndexSet) {
        do {
            try store.delete(at: offsets)
        } catch {
            deleteError = error.localizedDescription
        }
    }
}

private struct CardRow: View {
    let card: StoredCard
    let files: PhotoFiles

    var body: some View {
        HStack(alignment: .center, spacing: 14) {
            CardThumbnail(filename: card.thumbnailFilename, files: files)
            VStack(alignment: .leading, spacing: 3) {
                Text(card.name)
                    .font(.body.weight(.semibold))
                    .foregroundStyle(.primary)
                    .lineLimit(2)
                if !card.setName.isEmpty {
                    Text(card.setName)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
                if !card.collectorNumber.isEmpty {
                    Text(card.collectorNumber)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }
            Spacer(minLength: 8)
            Text("×\(card.quantity)")
                .font(.body.weight(.medium))
                .monospacedDigit()
                .foregroundStyle(.secondary)
        }
        .padding(.vertical, 4)
        .accessibilityElement(children: .combine)
    }
}

private struct CardThumbnail: View {
    let filename: String?
    let files: PhotoFiles
    @State private var image: UIImage?

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 3, style: .continuous)
                .fill(Color.primary.opacity(0.06))
            if let image {
                Image(uiImage: image)
                    .resizable()
                    .interpolation(.medium)
                    .scaledToFit()
                    .padding(2)
            }
        }
        .frame(width: 48, height: 67)
        .overlay {
            RoundedRectangle(cornerRadius: 3, style: .continuous)
                .strokeBorder(Color.primary.opacity(0.12), lineWidth: 0.5)
        }
        .accessibilityHidden(true)
        .task(id: filename) {
            image = await files.loadImage(filename: filename, kind: .thumbnail)
        }
    }
}
