import CoreTransferable
import PhotosUI
import SwiftUI
import UniformTypeIdentifiers

struct AddCardView: View {
    @Environment(CollectionStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    var onSaved: (UUID) -> Void

    @State private var name = ""
    @State private var setName = ""
    @State private var collectorNumber = ""
    @State private var quantity = 1
    @State private var pickerItem: PhotosPickerItem?
    @State private var imageData: Data?
    @State private var preview: UIImage?
    @State private var isSaving = false
    @State private var errorMessage: String?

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
            .navigationTitle("Add Card")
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
            .task(id: pickerItem) {
                await loadPickedPhoto()
            }
            .alert("Couldn't add card", isPresented: errorIsPresented) {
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

    private func loadPickedPhoto() async {
        guard let pickerItem else {
            imageData = nil
            preview = nil
            return
        }
        do {
            guard let picked = try await pickerItem.loadTransferable(type: PickedPhoto.self) else {
                imageData = nil
                preview = nil
                errorMessage = StoreError.unreadablePhoto.localizedDescription
                return
            }
            guard let image = UIImage(data: picked.data) else {
                imageData = nil
                preview = nil
                errorMessage = StoreError.unreadablePhoto.localizedDescription
                return
            }
            guard !Task.isCancelled else { return }
            imageData = picked.data
            preview = image
        } catch is CancellationError {
            return
        } catch {
            imageData = nil
            preview = nil
            errorMessage = StoreError.unreadablePhoto.localizedDescription
        }
    }

    private func save() {
        guard !trimmedName.isEmpty, !isSaving else { return }
        isSaving = true
        do {
            let id = try store.add(
                name: trimmedName,
                setName: setName.trimmingCharacters(in: .whitespacesAndNewlines),
                collectorNumber: collectorNumber.trimmingCharacters(in: .whitespacesAndNewlines),
                quantity: quantity,
                photoData: imageData
            )
            onSaved(id)
            dismiss()
        } catch {
            errorMessage = error.localizedDescription
            isSaving = false
        }
    }
}

struct PickedPhoto: Transferable {
    let data: Data

    static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(importedContentType: .image) { data in
            PickedPhoto(data: data)
        }
    }
}

struct PhotoPreview: View {
    let image: UIImage

    var body: some View {
        Color.stashCharcoal
            .overlay {
                Image(uiImage: image)
                    .resizable()
                    .interpolation(.high)
                    .scaledToFit()
                    .padding(24)
            }
            .frame(height: 340)
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            .listRowInsets(EdgeInsets(top: 8, leading: 0, bottom: 8, trailing: 0))
            .accessibilityLabel("Photo preview")
    }
}
