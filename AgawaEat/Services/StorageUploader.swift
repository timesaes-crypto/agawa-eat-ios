import Foundation
import FirebaseStorage

// Port de MediaUploader.kt — upload d'images vers Firebase Storage.
enum StorageUploader {
    /// Upload de données image, renvoie l'URL de téléchargement.
    static func uploadImage(_ data: Data, folder: String) async -> Resource<String> {
        let name = "\(UUID().uuidString).jpg"
        let ref = Storage.storage().reference().child("\(folder)/\(name)")
        let meta = StorageMetadata()
        meta.contentType = "image/jpeg"
        do {
            _ = try await ref.putDataAsync(data, metadata: meta)
            let url = try await ref.downloadURL()
            return .success(url.absoluteString)
        } catch {
            return .failure(error.localizedDescription)
        }
    }
}
