import SwiftUI
import GoogleSignIn

// Port de ClientOnboardingScreen.kt — 1ère commande : GPS → Google → SMS.
struct ClientOnboardingView: View {
    @EnvironmentObject var router: AppRouter
    @StateObject private var vm = ClientOnboardingViewModel()

    var body: some View {
        ZStack {
            KameatColors.background.ignoresSafeArea()
            VStack(spacing: 0) {
                KameatHeader(title: "Avant de commander", onBack: { router.pop() })
                stepIndicator
                ScrollView {
                    VStack(alignment: .leading, spacing: 20) {
                        switch vm.step {
                        case .location: locationStep
                        case .google:   googleStep
                        case .phone:    phoneStep
                        case .done:     EmptyView()
                        }
                        if let error = vm.error {
                            Text(error).font(KFont.bodySmall).foregroundColor(KameatColors.error)
                        }
                    }
                    .padding(24)
                }
            }
        }
        .onChange(of: vm.completed) { done in
            if done {
                router.pop()                 // retire l'onboarding
                router.push(.checkout)       // → paiement
            }
        }
    }

    // ── Indicateur d'étape ──────────────────────────────────────────────────────
    private var stepIndicator: some View {
        let steps: [OnboardingStep] = [.location, .google, .phone]
        let currentIndex = steps.firstIndex(of: vm.step) ?? (vm.step == .done ? 3 : 0)
        return HStack(spacing: 8) {
            ForEach(0..<steps.count, id: \.self) { i in
                Capsule().fill(i <= currentIndex ? KameatColors.gold : KameatColors.divider)
                    .frame(height: 6)
            }
        }
        .padding(.horizontal, 24).padding(.vertical, 12)
    }

    // ── Étape GPS ───────────────────────────────────────────────────────────────
    private var locationStep: some View {
        VStack(alignment: .leading, spacing: 16) {
            stepTitle("📍 Votre adresse de livraison", "On a besoin de votre position pour livrer vos plats.")
            KameatButton(title: vm.locationLoaded ? "Position détectée ✓" : "Détecter ma position GPS",
                         isLoading: vm.loadingLocation, systemIcon: "location.fill") {
                vm.loadLocation()
            }
            KameatTextField(label: "Numéro et rue", text: $vm.street, systemIcon: "house")
            HStack(spacing: 12) {
                KameatTextField(label: "Code postal", text: $vm.postalCode, keyboard: .numberPad)
                KameatTextField(label: "Ville", text: $vm.city)
            }
            KameatButton(title: "Continuer") { vm.confirmLocation() }
        }
    }

    // ── Étape Google ──────────────────────────────────────────────────────────────
    private var googleStep: some View {
        VStack(alignment: .leading, spacing: 16) {
            stepTitle("🔐 Connexion rapide", "Connectez-vous avec Google pour sécuriser votre compte.")
            KameatButton(title: "Continuer avec Google", isLoading: vm.isLoading, systemIcon: "g.circle.fill") {
                startGoogleSignIn()
            }
        }
    }

    // ── Étape SMS ─────────────────────────────────────────────────────────────────
    private var phoneStep: some View {
        VStack(alignment: .leading, spacing: 16) {
            stepTitle("📱 Vérification du téléphone", "On vérifie votre numéro par SMS pour la livraison.")
            KameatTextField(label: "Numéro (+33...)", text: $vm.phoneNumber, systemIcon: "phone", keyboard: .phonePad)
            if !vm.codeSent {
                KameatButton(title: "Recevoir le code SMS", isLoading: vm.isLoading) { vm.sendSmsCode() }
            } else {
                KameatTextField(label: "Code à 6 chiffres", text: $vm.smsCode, systemIcon: "number", keyboard: .numberPad)
                KameatButton(title: "Vérifier & finaliser", isLoading: vm.isLoading) { vm.verifySmsCode() }
                Button("Renvoyer le code") { vm.sendSmsCode() }
                    .font(KFont.labelMedium).foregroundColor(KameatColors.gold)
            }
        }
    }

    private func stepTitle(_ title: String, _ subtitle: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title).font(KFont.headlineSmall.weight(.bold)).foregroundColor(KameatColors.textPrimary)
            Text(subtitle).font(KFont.bodyMedium).foregroundColor(KameatColors.textSecondary)
        }
    }

    // ── Google Sign-In iOS ──────────────────────────────────────────────────────
    private func startGoogleSignIn() {
        guard let vc = UIApplication.shared.topViewController else {
            vm.onGoogleError("Impossible d'ouvrir Google Sign-In"); return
        }
        GIDSignIn.sharedInstance.signIn(withPresenting: vc) { result, error in
            if let error { vm.onGoogleError(error.localizedDescription); return }
            guard let user = result?.user,
                  let idToken = user.idToken?.tokenString else {
                vm.onGoogleError("Token Google manquant"); return
            }
            vm.onGoogleCredential(idToken: idToken, accessToken: user.accessToken.tokenString)
        }
    }
}
