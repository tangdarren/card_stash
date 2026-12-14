import PhotosUI
import SwiftUI

struct EditCardView: View {
    @Environment(CollectionStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    private let card: StoredCard

    @State private var name: String
    @State private var setName: String
    @State private var collectorNumber: String
    @State private var quantity: Int
    @State private var pickerItem: PhotosPickerItem?
    @State private var replacementPhoto: Data?
    @State private var preview: UIImage?
    @State private var isSaving = false
    @State private var errorMessage: String?

    init(card: StoredCard) {
        self.card = card
        _name = State(initialValue: card.name)
        _setName = State(initialValue: card.setName)
        _collectorNumber = State(initialValue: card.collectorNumber)
        _quantity = State(initialValue: card.quantity)
    }

    private var trimmedName: String {
        name.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    if let preview {
                        PhotoPreview(image: preview)
                    }
                    PhotosPicker(selection: $pickerItem, matching: .images) {
                        Label(preview == nil ? "Choose Photo" : "Change Photo", systemImage: "photo")
                    }
                }
                Section {
                    TextField("Pokémon name", text: $name)
                        .textInputAutocapitalization(.words)
                        .autocorrectionDisabled()
                    TextField("Set name", text: $setName)
                        .textInputAutocapitalization(.words)
                        .autocorrectionDisabled()
                    TextField("Collector number", text: $collectorNumber)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    Stepper(value: $quantity, in: 1...999) {
                        Text("Quantity: \(quantity)")
                            .monospacedDigit()
                    }
                }
            }
            .navigationTitle("Edit Card")
            .navigationBarTitleDisplayMode(.inline)
            .interactiveDismissDisabled(isSaving)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                    .disabled(isSaving)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(isSaving ? "Saving…" : "Save") {
                        save()
                    }
                    .disabled(trimmedName.isEmpty || isSaving)
                }
            }
            .task {
                let existing = await store.files.loadImage(filename: card.imageFilename, kind: .full)
                // A replacement picked while this load was in flight should stay on screen.
                if replacementPhoto == nil {
                    preview = existing
                }
            }
            .task(id: pickerItem) {
                await loadReplacementPhoto()
            }
            .alert("Couldn't save card", isPresented: errorIsPresented) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(errorMessage ?? "")
            }
        }
    }

    private var errorIsPresented: Binding<Bool> {
        Binding(
            get: { errorMessage != nil },
            set: { isPresented in
                if !isPresented {
                    errorMessage = nil
                }
            }
        )
    }

    private func loadReplacementPhoto() async {
        guard let pickerItem else { return }
        do {
            guard let picked = try await pickerItem.loadTransferable(type: PickedPhoto.self),
                  let image = UIImage(data: picked.data) else {
                errorMessage = StoreError.unreadablePhoto.localizedDescription
                return
            }
            guard !Task.isCancelled else { return }
            replacementPhoto = picked.data
            preview = image
        } catch is CancellationError {
            return
        } catch {
            errorMessage = StoreError.unreadablePhoto.localizedDescription
        }
    }

    private func save() {
        guard !trimmedName.isEmpty, !isSaving else { return }
        isSaving = true
        do {
            try store.update(
                id: card.id,
                name: trimmedName,
                setName: setName.trimmingCharacters(in: .whitespacesAndNewlines),
                collectorNumber: collectorNumber.trimmingCharacters(in: .whitespacesAndNewlines),
                quantity: quantity,
                photoData: replacementPhoto
            )
            dismiss()
        } catch {
            errorMessage = error.localizedDescription
            isSaving = false
        }
    }
}
