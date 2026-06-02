import SwiftUI
import PhotosUI

// Port de MediaPicker.kt — sélection photo (galerie) + upload Firebase Storage.
struct ImagePicker: View {
    let folder: String
    var label: String = "📸 Ajouter une photo"
    @Binding var imageUrl: String

    @State private var selection: PhotosPickerItem?
    @State private var preview: UIImage?
    @State private var uploading = false
    @State private var error: String?

    var body: some View {
        VStack(spacing: 8) {
            PhotosPicker(selection: $selection, matching: .images) {
                ZStack {
                    RoundedRectangle(cornerRadius: 14)
                        .fill(KameatColors.surface)
                        .frame(height: 160)
                        .overlay(RoundedRectangle(cornerRadius: 14)
                            .stroke(KameatColors.divider, style: StrokeStyle(lineWidth: 1, dash: [6])))
                    if let preview {
                        Image(uiImage: preview).resizable().scaledToFill()
                            .frame(height: 160).clipShape(RoundedRectangle(cornerRadius: 14))
                    } else if !imageUrl.isEmpty {
                        RemoteImage(url: imageUrl).frame(height: 160).clipShape(RoundedRectangle(cornerRadius: 14))
                    } else {
                        VStack(spacing: 8) {
                            Image(systemName: "camera.fill").font(.system(size: 28)).foregroundColor(KameatColors.gold)
                            Text(label).font(KFont.bodyMedium).foregroundColor(KameatColors.textSecondary)
                        }
                    }
                    if uploading {
                        ProgressView().tint(KameatColors.gold)
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                            .background(KameatColors.overlay).clipShape(RoundedRectangle(cornerRadius: 14))
                    }
                }
            }
            if let error { Text(error).font(KFont.bodySmall).foregroundColor(KameatColors.error) }
        }
        .onChange(of: selection) { item in
            guard let item else { return }
            Task { await upload(item) }
        }
    }

    private func upload(_ item: PhotosPickerItem) async {
        uploading = true; error = nil
        guard let data = try? await item.loadTransferable(type: Data.self),
              let uiImage = UIImage(data: data) else {
            uploading = false; error = "Image illisible"; return
        }
        preview = uiImage
        // Compression JPEG pour réduire la taille.
        let jpeg = uiImage.jpegData(compressionQuality: 0.8) ?? data
        switch await StorageUploader.uploadImage(jpeg, folder: folder) {
        case .success(let url): imageUrl = url
        case .failure(let m): error = m
        case .loading: break
        }
        uploading = false
    }
}
