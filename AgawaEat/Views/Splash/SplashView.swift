import SwiftUI

// Port de SplashScreen.kt
struct SplashView: View {
    @EnvironmentObject var router: AppRouter
    @EnvironmentObject var auth: AuthViewModel

    @State private var logoScale: CGFloat = 0.3
    @State private var glow = false

    var body: some View {
        ZStack {
            RadialGradient(colors: [Color(hex: 0x1A1200), KameatColors.background],
                           center: .center, startRadius: 0, endRadius: 600)
                .ignoresSafeArea()

            // Voile africain animé
            LinearGradient(colors: [KameatColors.gold.opacity(glow ? 0.07 : 0.03), .clear,
                                    KameatColors.copper.opacity(glow ? 0.035 : 0.015)],
                           startPoint: .topLeading, endPoint: .bottomTrailing)
                .ignoresSafeArea()

            Image("AgawaLogo")
                .resizable()
                .scaledToFit()
                .frame(width: 280, height: 280)
                .scaleEffect(logoScale)

            VStack {
                Spacer()
                ProgressView().tint(KameatColors.gold).padding(.bottom, 60)
            }
        }
        .onAppear {
            withAnimation(.spring(response: 0.6, dampingFraction: 0.55)) { logoScale = 1 }
            withAnimation(.easeInOut(duration: 1.5).repeatForever(autoreverses: true)) { glow = true }
            Task {
                try? await Task.sleep(nanoseconds: 2_200_000_000)
                if auth.loggedIn, let user = auth.user {
                    router.goHome(for: user.userType.rawValue)
                } else {
                    router.setRoot(.onboarding)
                }
            }
        }
    }
}

// ── Emblème AGAWA EAT (A doré dans un anneau or) ────────────────────────────────
struct AgawaLogoMark: View {
    var size: CGFloat = 120
    var body: some View {
        VStack(spacing: 16) {
            ZStack {
                Circle()
                    .stroke(AngularGradient(colors: [KameatColors.gold, KameatColors.goldDark, KameatColors.gold],
                                            center: .center), lineWidth: 3)
                    .frame(width: size, height: size)
                Text("A")
                    .font(.system(size: size * 0.5, weight: .black))
                    .foregroundColor(KameatColors.gold)
            }
            Text("AGAWA EAT")
                .font(.system(size: size * 0.16, weight: .black))
                .tracking(4)
                .foregroundColor(KameatColors.gold)
        }
    }
}
