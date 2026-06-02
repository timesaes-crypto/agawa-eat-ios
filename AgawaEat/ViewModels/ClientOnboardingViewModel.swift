import Foundation

/// Étapes de l'onboarding client à la 1ère commande.
enum OnboardingStep { case location, google, phone, done }

// Port de ClientOnboardingViewModel.kt (GPS + Google + SMS).
@MainActor
final class ClientOnboardingViewModel: ObservableObject {
    @Published var step: OnboardingStep = .location
    // GPS
    @Published var latitude: Double = 0
    @Published var longitude: Double = 0
    @Published var street = ""
    @Published var city = ""
    @Published var postalCode = ""
    @Published var locationLoaded = false
    @Published var loadingLocation = false
    // Google
    @Published var googleSignedIn = false
    @Published var displayName = ""
    @Published var email = ""
    // Phone
    @Published var phoneNumber = ""
    @Published var codeSent = false
    @Published var verificationId = ""
    @Published var smsCode = ""
    @Published var phoneVerified = false
    // Global
    @Published var isLoading = false
    @Published var error: String?
    @Published var completed = false

    private let repo = AuthRepository.shared

    // ── Étape 1 : GPS ───────────────────────────────────────────────────────────
    func loadLocation(manualStreet: String = "") {
        Task {
            loadingLocation = true; error = nil
            guard let loc = await LocationManager.shared.currentLocation() else {
                loadingLocation = false; error = "Activez la localisation GPS"
                return
            }
            let detectedCity = await LocationManager.shared.city(latitude: loc.0, longitude: loc.1) ?? ""
            latitude = loc.0
            longitude = loc.1
            city = detectedCity
            if !manualStreet.isEmpty { street = manualStreet }
            locationLoaded = true
            loadingLocation = false
        }
    }

    func confirmLocation() {
        if !locationLoaded && city.isEmpty {
            error = "Chargez votre position d'abord"; return
        }
        step = .google; error = nil
    }

    // ── Étape 2 : Google ────────────────────────────────────────────────────────
    /// Appelé par la vue après GoogleSignIn-iOS (idToken + accessToken).
    func onGoogleCredential(idToken: String, accessToken: String) {
        Task {
            isLoading = true; error = nil
            switch await repo.signInWithGoogle(idToken: idToken, accessToken: accessToken) {
            case .success(let u):
                isLoading = false
                googleSignedIn = true
                displayName = u.displayName ?? ""
                email = u.email ?? ""
                step = .phone
            case .failure(let m): isLoading = false; error = m
            case .loading: break
            }
        }
    }

    func onGoogleError(_ message: String) { error = message; isLoading = false }

    // ── Étape 3 : Téléphone SMS ──────────────────────────────────────────────────
    func sendSmsCode() {
        let phone = phoneNumber.trimmingCharacters(in: .whitespaces)
        guard phone.count >= 8 else { error = "Numéro invalide"; return }
        Task {
            isLoading = true; error = nil
            switch await repo.startPhoneVerification(phone) {
            case .success(let id):
                isLoading = false; codeSent = true; verificationId = id
            case .failure(let m): isLoading = false; error = m
            case .loading: break
            }
        }
    }

    func verifySmsCode() {
        guard smsCode.count >= 6 else { error = "Code à 6 chiffres"; return }
        Task {
            isLoading = true; error = nil
            switch await repo.linkPhoneCredential(verificationID: verificationId, smsCode: smsCode) {
            case .success:
                phoneVerified = true
                await saveProfile()
            case .failure(let m): isLoading = false; error = m
            case .loading: break
            }
        }
    }

    // ── Sauvegarde finale du profil ──────────────────────────────────────────────
    private func saveProfile() async {
        let names = displayName.split(separator: " ", maxSplits: 1).map(String.init)
        var address = UserAddress()
        address.id = UUID().uuidString
        address.label = "Maison"
        address.street = street
        address.city = city
        address.postalCode = postalCode
        address.country = "France"
        address.latitude = latitude
        address.longitude = longitude
        address.isDefault = true

        switch await repo.saveClientProfile(
            firstName: names.first ?? "",
            lastName: names.count > 1 ? names[1] : "",
            phone: phoneNumber, address: address
        ) {
        case .success: isLoading = false; completed = true; step = .done
        case .failure(let m): isLoading = false; error = m
        case .loading: break
        }
    }

    func clearError() { error = nil }
}
