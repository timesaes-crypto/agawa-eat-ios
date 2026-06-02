import SwiftUI

// ════════════════════════════════════════════════════════════════════════════
//  Port de LoginScreen.kt / RegisterScreen.kt (auth e-mail restaurant & livreur)
// ════════════════════════════════════════════════════════════════════════════

struct LoginView: View {
    let userType: String
    @EnvironmentObject var router: AppRouter
    @EnvironmentObject var auth: AuthViewModel

    @State private var email = ""
    @State private var password = ""
    @State private var didAttempt = false

    private var roleLabel: String { userType == "RESTAURANT" ? "Restaurant" : "Livreur" }

    var body: some View {
        ZStack {
            KameatColors.background.ignoresSafeArea()
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    KameatHeader(title: "Connexion", onBack: { router.pop() })
                    VStack(spacing: 6) {
                        AgawaLogoMark(size: 90)
                        Text("Espace \(roleLabel)").font(KFont.titleMedium).foregroundColor(KameatColors.textSecondary)
                    }
                    .frame(maxWidth: .infinity).padding(.vertical, 12)

                    KameatTextField(label: "Adresse e-mail", text: $email, systemIcon: "envelope", keyboard: .emailAddress)
                    KameatTextField(label: "Mot de passe", text: $password, systemIcon: "lock", isSecure: true)

                    Button("Mot de passe oublié ?") { router.push(.forgotPassword) }
                        .font(KFont.labelMedium).foregroundColor(KameatColors.gold)
                        .frame(maxWidth: .infinity, alignment: .trailing)

                    if let error = auth.error {
                        Text(error).font(KFont.bodySmall).foregroundColor(KameatColors.error)
                    }

                    KameatButton(title: "Se connecter", isLoading: auth.isLoading) {
                        didAttempt = true
                        auth.clearError()
                        auth.signIn(email: email, password: password)
                    }

                    HStack(spacing: 4) {
                        Text("Pas encore de compte ?").font(KFont.bodyMedium).foregroundColor(KameatColors.textSecondary)
                        Button("S'inscrire") { router.push(.register(userType: userType)) }
                            .font(KFont.labelMedium.weight(.bold)).foregroundColor(KameatColors.gold)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.top, 8)
                }
                .padding(.horizontal, 24)
            }
        }
        .onChange(of: auth.isLoggedIn) { loggedIn in
            if loggedIn && didAttempt, let user = auth.user {
                router.goHome(for: user.userType.rawValue)
            }
        }
    }
}

struct RegisterView: View {
    let userType: String
    @EnvironmentObject var router: AppRouter
    @EnvironmentObject var auth: AuthViewModel

    @State private var firstName = ""
    @State private var lastName = ""
    @State private var email = ""
    @State private var phone = ""
    @State private var password = ""
    @State private var didAttempt = false

    private var roleLabel: String { userType == "RESTAURANT" ? "Restaurant" : "Livreur" }

    var body: some View {
        ZStack {
            KameatColors.background.ignoresSafeArea()
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    KameatHeader(title: "Inscription \(roleLabel)", onBack: { router.pop() })

                    KameatTextField(label: "Prénom", text: $firstName, systemIcon: "person")
                    KameatTextField(label: "Nom", text: $lastName, systemIcon: "person")
                    KameatTextField(label: "Adresse e-mail", text: $email, systemIcon: "envelope", keyboard: .emailAddress)
                    KameatTextField(label: "Téléphone", text: $phone, systemIcon: "phone", keyboard: .phonePad)
                    KameatTextField(label: "Mot de passe (min. 6 caractères)", text: $password, systemIcon: "lock", isSecure: true)

                    if let error = auth.error {
                        Text(error).font(KFont.bodySmall).foregroundColor(KameatColors.error)
                    }

                    KameatButton(title: "Créer mon compte", isLoading: auth.isLoading,
                                 enabled: !firstName.isEmpty && !email.isEmpty && password.count >= 6) {
                        didAttempt = true
                        auth.clearError()
                        auth.register(email: email, password: password, firstName: firstName,
                                      lastName: lastName, phone: phone,
                                      userType: UserType(rawValue: userType) ?? .CLIENT)
                    }

                    Text("🔒 Une vérification d'identité sera requise pour activer votre compte.")
                        .font(KFont.labelSmall).foregroundColor(KameatColors.warning)
                        .padding(.top, 4)
                }
                .padding(.horizontal, 24).padding(.bottom, 24)
            }
        }
        .onChange(of: auth.isLoggedIn) { loggedIn in
            guard loggedIn && didAttempt else { return }
            // Après inscription → écran d'enregistrement métier (restaurant / livreur).
            switch userType {
            case "RESTAURANT": router.setRoot(.restaurantDashboard); router.push(.restaurantRegistration)
            case "DELIVERY":   router.setRoot(.deliveryDashboard); router.push(.deliveryRegistration)
            default:           router.setRoot(.clientHome)
            }
        }
    }
}

struct ForgotPasswordView: View {
    @EnvironmentObject var router: AppRouter
    @EnvironmentObject var auth: AuthViewModel
    @State private var email = ""
    @State private var sent = false

    var body: some View {
        ZStack {
            KameatColors.background.ignoresSafeArea()
            VStack(alignment: .leading, spacing: 20) {
                KameatHeader(title: "Mot de passe oublié", onBack: { router.pop() })
                Text("Entrez votre e-mail, nous vous enverrons un lien de réinitialisation.")
                    .font(KFont.bodyMedium).foregroundColor(KameatColors.textSecondary)
                KameatTextField(label: "Adresse e-mail", text: $email, systemIcon: "envelope", keyboard: .emailAddress)
                if sent {
                    Text("✓ E-mail envoyé ! Vérifiez votre boîte de réception.")
                        .font(KFont.bodyMedium).foregroundColor(KameatColors.success)
                }
                if let error = auth.error {
                    Text(error).font(KFont.bodySmall).foregroundColor(KameatColors.error)
                }
                KameatButton(title: "Envoyer le lien", isLoading: auth.isLoading) {
                    auth.sendPasswordReset(email: email) { sent = true }
                }
                Spacer()
            }
            .padding(.horizontal, 24)
        }
    }
}
