import SwiftUI

// Port de ProfileSelectionScreen.kt
struct ProfileSelectionView: View {
    @EnvironmentObject var router: AppRouter
    @State private var selectedIndex = -1

    private struct ProfileOption {
        let emoji: String; let title: String; let subtitle: String
        let description: String; let color: Color; let requiresAccount: Bool
    }

    private let options = [
        ProfileOption(emoji: "🛍️", title: "Client", subtitle: "Je veux commander",
                      description: "Parcourez les restaurants, commandez vos plats favoris et suivez vos livraisons. Pas de compte requis.",
                      color: KameatColors.gold, requiresAccount: false),
        ProfileOption(emoji: "🍳", title: "Restaurant", subtitle: "Je gère mon restaurant",
                      description: "Créez votre espace restaurant, gérez vos menus, commandes et statistiques. Compte requis.",
                      color: KameatColors.copper, requiresAccount: true),
        ProfileOption(emoji: "🛵", title: "Livreur", subtitle: "Je livre les commandes",
                      description: "Rejoignez notre réseau de livreurs. Gardez 100% de vos revenus. Abonnement mensuel seulement.",
                      color: KameatColors.africanOrange, requiresAccount: true)
    ]

    var body: some View {
        ZStack {
            KameatColors.background.ignoresSafeArea()
            ScrollView {
                VStack(spacing: 0) {
                    Spacer().frame(height: 48)
                    Text("AGAWA EAT").font(KFont.headlineMedium.weight(.black)).tracking(3)
                        .foregroundColor(KameatColors.gold)
                    Spacer().frame(height: 8)
                    Text("Qui êtes-vous ?").font(KFont.headlineLarge.weight(.bold))
                        .foregroundColor(KameatColors.textPrimary)
                    Spacer().frame(height: 8)
                    Text("Choisissez votre profil pour accéder à une expérience personnalisée")
                        .font(KFont.bodyLarge).foregroundColor(KameatColors.textSecondary)
                        .multilineTextAlignment(.center)
                    Spacer().frame(height: 40)

                    ForEach(Array(options.enumerated()), id: \.offset) { idx, option in
                        profileCard(option, isSelected: selectedIndex == idx)
                            .onTapGesture { withAnimation(.easeInOut(duration: 0.25)) { selectedIndex = idx } }
                            .padding(.bottom, 16)
                    }

                    if selectedIndex >= 0 {
                        let option = options[selectedIndex]
                        VStack(spacing: 12) {
                            if !option.requiresAccount {
                                Text("✓ Pas de compte requis — entrez directement")
                                    .font(KFont.bodySmall).foregroundColor(KameatColors.success)
                            }
                            Button {
                                continueAction()
                            } label: {
                                Text("Continuer en tant que \(option.title)")
                                    .font(KFont.labelLarge.weight(.bold))
                                    .foregroundColor(option.color == KameatColors.gold ? KameatColors.textOnGold : .white)
                                    .frame(maxWidth: .infinity).frame(height: 54)
                                    .background(LinearGradient(colors: [option.color, option.color.opacity(0.8)],
                                                               startPoint: .leading, endPoint: .trailing))
                                    .clipShape(RoundedRectangle(cornerRadius: 16))
                            }
                            .buttonStyle(.plain)
                        }
                        .padding(.top, 8)
                        .transition(.opacity.combined(with: .move(edge: .bottom)))
                    }

                    Spacer().frame(height: 32)
                }
                .padding(24)
            }
        }
        .animation(.easeInOut, value: selectedIndex)
    }

    private func continueAction() {
        switch selectedIndex {
        case 0: router.setRoot(.clientHome)              // navigation 100% libre, aucune auth pour parcourir
        case 1: router.push(.login(userType: "RESTAURANT"))
        case 2: router.push(.login(userType: "DELIVERY"))
        default: break
        }
    }

    @ViewBuilder
    private func profileCard(_ option: ProfileOption, isSelected: Bool) -> some View {
        HStack(spacing: 16) {
            ZStack {
                Circle().fill(option.color.opacity(0.15)).frame(width: 64, height: 64)
                Text(option.emoji).font(.system(size: 30))
            }
            VStack(alignment: .leading, spacing: 4) {
                Text(option.title).font(KFont.titleMedium.weight(.bold))
                    .foregroundColor(isSelected ? option.color : KameatColors.textPrimary)
                Text(option.subtitle).font(KFont.bodySmall.weight(.medium)).foregroundColor(KameatColors.textSecondary)
                Text(option.description).font(KFont.bodySmall).foregroundColor(KameatColors.textTertiary)
                if option.requiresAccount {
                    Text("🔒 Compte avec vérification d'identité requis")
                        .font(KFont.labelSmall).foregroundColor(KameatColors.warning)
                }
            }
            Spacer(minLength: 0)
            if isSelected {
                ZStack {
                    Circle().fill(option.color).frame(width: 24, height: 24)
                    Image(systemName: "checkmark").font(.system(size: 12, weight: .bold))
                        .foregroundColor(option.color == KameatColors.gold ? KameatColors.textOnGold : .white)
                }
            }
        }
        .padding(20)
        .background(isSelected ? option.color.opacity(0.08) : KameatColors.surface)
        .clipShape(RoundedRectangle(cornerRadius: 20))
        .overlay(RoundedRectangle(cornerRadius: 20)
            .stroke(isSelected ? option.color : KameatColors.divider, lineWidth: isSelected ? 2 : 1))
    }
}
