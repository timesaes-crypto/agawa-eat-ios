import Foundation
import FirebaseAuth
import FirebaseFirestore
import FirebaseMessaging

// Port de AuthRepository.kt — Firebase Auth + Firestore (profils).
final class AuthRepository {
    static let shared = AuthRepository()

    private let auth = Auth.auth()
    private let db = Firestore.firestore()

    var currentUser: FirebaseAuth.User? { auth.currentUser }
    var isLoggedIn: Bool { auth.currentUser != nil }

    // Écoute du profil users/{uid} en temps réel.
    func observeCurrentUser(_ callback: @escaping (User?) -> Void) -> ListenerRegistration? {
        guard let uid = auth.currentUser?.uid else { callback(nil); return nil }
        return db.collection("users").document(uid)
            .addSnapshotListener { snap, _ in
                callback(try? snap?.data(as: User.self))
            }
    }

    func signInWithEmail(_ email: String, _ password: String) async -> Resource<User> {
        do {
            let result = try await auth.signIn(withEmail: email, password: password)
            let uid = result.user.uid
            let snap = try await db.collection("users").document(uid).getDocument()
            if let user = try? snap.data(as: User.self) {
                return .success(user)
            }
            return .failure("Profil introuvable")
        } catch {
            return .failure(error.localizedDescription)
        }
    }

    func registerWithEmail(
        email: String, password: String, firstName: String,
        lastName: String, phone: String, userType: UserType
    ) async -> Resource<User> {
        do {
            let result = try await auth.createUser(withEmail: email, password: password)
            let uid = result.user.uid
            var user = User()
            user.id = uid
            user.email = email
            user.phone = phone
            user.firstName = firstName
            user.lastName = lastName
            user.displayName = "\(firstName) \(lastName)"
            user.userType = userType
            try db.collection("users").document(uid).setData(from: user)
            return .success(user)
        } catch {
            return .failure(error.localizedDescription)
        }
    }

    // ── Onboarding client : Google + SMS ────────────────────────────────────────

    /// Connexion via Google (idToken + accessToken depuis GoogleSignIn-iOS). Crée le profil CLIENT.
    func signInWithGoogle(idToken: String, accessToken: String) async -> Resource<FirebaseAuth.User> {
        do {
            let credential = GoogleAuthProvider.credential(withIDToken: idToken, accessToken: accessToken)
            let result = try await auth.signIn(with: credential)
            let fbUser = result.user
            let existing = try await db.collection("users").document(fbUser.uid).getDocument()
            if !existing.exists {
                let names = (fbUser.displayName ?? "").split(separator: " ", maxSplits: 1).map(String.init)
                var user = User()
                user.id = fbUser.uid
                user.email = fbUser.email ?? ""
                user.firstName = names.first ?? ""
                user.lastName = names.count > 1 ? names[1] : ""
                user.displayName = fbUser.displayName ?? "Client"
                user.profileImageUrl = fbUser.photoURL?.absoluteString ?? ""
                user.userType = .CLIENT
                try db.collection("users").document(fbUser.uid).setData(from: user)
            }
            return .success(fbUser)
        } catch {
            return .failure(error.localizedDescription)
        }
    }

    /// Démarre la vérification SMS, renvoie le verificationID.
    func startPhoneVerification(_ phoneNumber: String) async -> Resource<String> {
        do {
            let id = try await PhoneAuthProvider.provider()
                .verifyPhoneNumber(phoneNumber, uiDelegate: nil)
            return .success(id)
        } catch {
            return .failure(error.localizedDescription)
        }
    }

    /// Lie le numéro vérifié (SMS) au compte Google déjà connecté, ou connecte par téléphone.
    func linkPhoneCredential(verificationID: String, smsCode: String) async -> Resource<Void> {
        let credential = PhoneAuthProvider.provider().credential(
            withVerificationID: verificationID, verificationCode: smsCode
        )
        do {
            if let current = auth.currentUser {
                // Lier le téléphone au compte Google existant (ignore si déjà lié).
                _ = try? await current.link(with: credential)
                try await db.collection("users").document(current.uid)
                    .setData(["phone": current.phoneNumber ?? ""], merge: true)
            } else {
                _ = try await auth.signIn(with: credential)
            }
            return .success(())
        } catch {
            return .failure(error.localizedDescription)
        }
    }

    /// Sauvegarde les infos client (nom, tél, adresse GPS).
    func saveClientProfile(firstName: String, lastName: String, phone: String, address: UserAddress) async -> Resource<Void> {
        guard let uid = auth.currentUser?.uid else { return .failure("Non connecté") }
        do {
            let addressData = try Firestore.Encoder().encode(address)
            try await db.collection("users").document(uid).setData([
                "firstName": firstName,
                "lastName": lastName,
                "displayName": "\(firstName) \(lastName)".trimmingCharacters(in: .whitespaces),
                "phone": phone,
                "addresses": [addressData],
                "userType": UserType.CLIENT.rawValue
            ], merge: true)
            return .success(())
        } catch {
            return .failure(error.localizedDescription)
        }
    }

    /// Crée le profil livreur dans `drivers` (id = uid, statut PENDING).
    func createDriverProfile(_ driver: DeliveryDriver) async -> Resource<Void> {
        guard let uid = auth.currentUser?.uid else { return .failure("Non connecté") }
        do {
            var d = driver
            d.id = uid
            d.userId = uid
            try db.collection("drivers").document(uid).setData(from: d)
            return .success(())
        } catch {
            return .failure(error.localizedDescription)
        }
    }

    func updateUser(_ userId: String, _ updates: [String: Any]) async -> Resource<Void> {
        do {
            try await db.collection("users").document(userId).updateData(updates)
            return .success(())
        } catch { return .failure(error.localizedDescription) }
    }

    func sendPasswordReset(_ email: String) async -> Resource<Void> {
        do {
            try await auth.sendPasswordReset(withEmail: email)
            return .success(())
        } catch { return .failure(error.localizedDescription) }
    }

    func getUserById(_ userId: String) async -> Resource<User> {
        do {
            let snap = try await db.collection("users").document(userId).getDocument()
            if let user = try? snap.data(as: User.self) { return .success(user) }
            return .failure("Utilisateur introuvable")
        } catch { return .failure(error.localizedDescription) }
    }

    /// Récupère le token FCM courant et le sauvegarde sur le profil.
    func updateFcmToken() async {
        guard let uid = auth.currentUser?.uid else { return }
        do {
            let token = try await Messaging.messaging().token()
            try await db.collection("users").document(uid).setData(["fcmToken": token], merge: true)
        } catch {
            // sans réseau ou doc absent → ignoré, retentera plus tard
        }
    }

    func signOut() { try? auth.signOut() }
}
