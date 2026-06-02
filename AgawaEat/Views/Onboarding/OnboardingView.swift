import SwiftUI

// Port de OnboardingScreen.kt — intro premium afro (carrousel 3 pages).
struct OnboardingView: View {
    @EnvironmentObject var router: AppRouter
    @State private var page = 0

    private struct Slide: Identifiable {
        let id = UUID(); let emoji: String; let title: String; let subtitle: String
    }
    private let slides = [
        Slide(emoji: "🍲", title: "L'Afrique & les Caraïbes\nchez vous",
              subtitle: "Découvrez les meilleurs restaurants afro-descendants près de vous — africains, antillais, afro-latinos."),
        Slide(emoji: "⚡", title: "Livraison rapide,\ncommissions justes",
              subtitle: "10–15% pour les restaurants, 0% pour les livreurs. Une plateforme qui valorise la gastronomie noire."),
        Slide(emoji: "❤️", title: "Une expérience\npremium et fière",
              subtitle: "Suivi en temps réel, paiements sécurisés (carte & Mobile Money), fidélité récompensée.")
    ]

    var body: some View {
        ZStack {
            KameatColors.background.ignoresSafeArea()
            VStack(spacing: 0) {
                HStack {
                    Spacer()
                    Button("Passer") { router.setRoot(.profileSelection) }
                        .font(KFont.labelMedium).foregroundColor(KameatColors.textSecondary)
                        .padding()
                }
                TabView(selection: $page) {
                    ForEach(Array(slides.enumerated()), id: \.offset) { idx, slide in
                        VStack(spacing: 24) {
                            Text(slide.emoji).font(.system(size: 96))
                            Text(slide.title).font(KFont.headlineMedium.weight(.bold))
                                .multilineTextAlignment(.center).foregroundColor(KameatColors.textPrimary)
                            Text(slide.subtitle).font(KFont.bodyLarge)
                                .multilineTextAlignment(.center).foregroundColor(KameatColors.textSecondary)
                                .padding(.horizontal, 32)
                        }
                        .tag(idx)
                    }
                }
                .tabViewStyle(.page(indexDisplayMode: .never))

                // Indicateurs
                HStack(spacing: 8) {
                    ForEach(0..<slides.count, id: \.self) { i in
                        Capsule().fill(i == page ? KameatColors.gold : KameatColors.divider)
                            .frame(width: i == page ? 24 : 8, height: 8)
                            .animation(.spring(), value: page)
                    }
                }
                .padding(.vertical, 24)

                KameatButton(title: page == slides.count - 1 ? "Commencer" : "Suivant") {
                    if page == slides.count - 1 { router.setRoot(.profileSelection) }
                    else { withAnimation { page += 1 } }
                }
                .padding(.horizontal, 24).padding(.bottom, 32)
            }
        }
    }
}
