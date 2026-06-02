import SwiftUI
import FirebaseFirestore

// ════════════════════════════════════════════════════════════════════════════
//  Port de OtherClientScreens.kt — Recherche / Favoris / Profil / Fidélité /
//  Notifications / Adresses
// ════════════════════════════════════════════════════════════════════════════

struct SearchView: View {
    @EnvironmentObject var router: AppRouter
    @StateObject private var home = HomeViewModel()
    @State private var searchText = ""

    private let popular = ["Poulet braisé", "Jollof Rice", "Attiéké", "Mafé", "Accras", "Bokits", "Aloko", "Yassa"]

    var body: some View {
        ZStack {
            KameatColors.background.ignoresSafeArea()
            VStack(spacing: 0) {
                HStack(spacing: 8) {
                    Button { router.pop() } label: {
                        Image(systemName: "chevron.left").foregroundColor(KameatColors.gold).frame(width: 40, height: 40)
                    }
                    HStack(spacing: 8) {
                        Image(systemName: "magnifyingglass").foregroundColor(KameatColors.gold)
                        TextField("", text: $searchText,
                                  prompt: Text("Restaurant, plat, cuisine...").foregroundColor(KameatColors.textTertiary))
                            .foregroundColor(KameatColors.textPrimary)
                        if !searchText.isEmpty {
                            Button { searchText = "" } label: { Image(systemName: "xmark").foregroundColor(KameatColors.textTertiary) }
                        }
                    }
                    .padding(.horizontal, 14).frame(height: 50)
                    .background(KameatColors.surfaceVariant).clipShape(RoundedRectangle(cornerRadius: 16))
                }
                .padding(16)

                if searchText.isEmpty {
                    ScrollView {
                        VStack(alignment: .leading, spacing: 0) {
                            Text("Recherches populaires").font(KFont.titleSmall.weight(.bold))
                                .foregroundColor(KameatColors.textPrimary).padding(.bottom, 12)
                            ForEach(popular, id: \.self) { term in
                                Button { searchText = term } label: {
                                    HStack(spacing: 12) {
                                        Image(systemName: "chart.line.uptrend.xyaxis").foregroundColor(KameatColors.gold)
                                        Text(term).font(KFont.bodyMedium).foregroundColor(KameatColors.textPrimary)
                                        Spacer()
                                    }.padding(.vertical, 10)
                                }
                                .buttonStyle(.plain)
                                Divider().background(KameatColors.divider)
                            }
                        }.padding(16)
                    }
                } else {
                    let results = home.filteredRestaurants
                    if results.isEmpty {
                        Spacer()
                        EmptyState(systemIcon: "magnifyingglass", title: "Aucun résultat", subtitle: "Essayez avec d'autres termes")
                        Spacer()
                    } else {
                        ScrollView {
                            VStack(spacing: 14) {
                                Text("\(results.count) résultat(s) pour « \(searchText) »")
                                    .font(KFont.bodySmall).foregroundColor(KameatColors.textSecondary)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                ForEach(results) { r in
                                    RestaurantCard(restaurant: r) { router.push(.restaurantDetail(id: r.id ?? "")) }
                                }
                            }.padding(16)
                        }
                    }
                }
            }
        }
        .onChange(of: searchText) { home.search($0) }
    }
}

struct FavoritesView: View {
    @EnvironmentObject var router: AppRouter
    var body: some View {
        ZStack {
            KameatColors.background.ignoresSafeArea()
            VStack(spacing: 0) {
                KameatHeader(title: "Mes Favoris ❤️", onBack: { router.pop() })
                Spacer()
                EmptyState(systemIcon: "heart", title: "Aucun favori",
                           subtitle: "Ajoutez des restaurants à vos favoris pour les retrouver rapidement")
                Spacer()
            }
        }
    }
}

struct ClientProfileView: View {
    @EnvironmentObject var router: AppRouter
    @EnvironmentObject var auth: AuthViewModel
    @State private var showAbout = false

    var body: some View {
        ZStack {
            KameatColors.background.ignoresSafeArea()
            VStack(spacing: 0) {
                KameatHeader(title: "Mon Profil", onBack: { router.pop() })
                ScrollView {
                    VStack(spacing: 0) {
                        header
                        Divider().background(KameatColors.divider)
                        menuItem("star.circle.fill", "Programme fidélité") { router.push(.loyalty) }
                        menuItem("location.fill", "Mes adresses") { router.push(.addresses) }
                        menuItem("bell.fill", "Notifications") { router.push(.notifications) }
                        menuItem("questionmark.circle.fill", "Aide & Support") { openMail() }
                        menuItem("info.circle.fill", "À propos d'AGAWA EAT") { showAbout = true }
                        menuItem("star.fill", "Noter l'application") { openAppStore() }
                        Divider().background(KameatColors.divider).padding(.top, 16)
                        menuItem("rectangle.portrait.and.arrow.right", "Déconnexion", tint: KameatColors.error) {
                            auth.signOut()
                            router.setRoot(.profileSelection)
                        }
                        Spacer().frame(height: 32)
                    }
                }
            }
        }
        .alert("AGAWA EAT", isPresented: $showAbout) {
            Button("Fermer", role: .cancel) {}
        } message: {
            Text("L'excellence afro dans votre assiette.\nLa plateforme de référence des cuisines africaines, antillaises, afro-latino et soul food.\n\nVersion 1.0.0")
        }
    }

    private var header: some View {
        VStack(spacing: 12) {
            ZStack {
                Circle().fill(KameatColors.goldSubtle).frame(width: 80, height: 80)
                    .overlay(Circle().stroke(KameatColors.gold, lineWidth: 2))
                Text(String(auth.user?.firstName.prefix(1) ?? "?").uppercased())
                    .font(KFont.headlineMedium.weight(.bold)).foregroundColor(KameatColors.gold)
            }
            Text(auth.user?.displayName ?? "Utilisateur").font(KFont.titleLarge.weight(.bold)).foregroundColor(KameatColors.textPrimary)
            Text(auth.user?.email ?? "").font(KFont.bodyMedium).foregroundColor(KameatColors.textSecondary)
            Text("⭐ \(auth.user?.loyaltyTier ?? "Bronze") • \(auth.user?.loyaltyPoints ?? 0) pts")
                .font(KFont.labelMedium.weight(.semibold)).foregroundColor(KameatColors.gold)
                .padding(.horizontal, 16).padding(.vertical, 6)
                .background(KameatColors.goldSubtle).clipShape(Capsule())
        }
        .frame(maxWidth: .infinity)
        .padding(24)
        .background(LinearGradient(colors: [KameatColors.surface, KameatColors.background], startPoint: .top, endPoint: .bottom))
    }

    private func menuItem(_ icon: String, _ label: String, tint: Color = KameatColors.textSecondary, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 16) {
                Image(systemName: icon).foregroundColor(tint).frame(width: 22)
                Text(label).font(KFont.bodyMedium)
                    .foregroundColor(tint == KameatColors.error ? KameatColors.error : KameatColors.textPrimary)
                Spacer()
                Image(systemName: "chevron.right").font(.system(size: 14)).foregroundColor(KameatColors.textTertiary)
            }
            .padding(.horizontal, 20).padding(.vertical, 14)
        }
        .buttonStyle(.plain)
    }

    private func openMail() {
        if let url = URL(string: "mailto:support@agawaeat.com") { UIApplication.shared.open(url) }
    }
    private func openAppStore() {
        if let url = URL(string: "https://apps.apple.com/") { UIApplication.shared.open(url) }
    }
}

struct LoyaltyView: View {
    @EnvironmentObject var router: AppRouter
    @EnvironmentObject var auth: AuthViewModel

    private let tiers: [(String, String, String)] = [
        ("🥉", "Bronze — 0 à 499 pts", "5% de remise"),
        ("🥈", "Silver — 500 à 1999 pts", "10% de remise"),
        ("🥇", "Gold — 2000 à 4999 pts", "15% + livraison gratuite"),
        ("💎", "Platinum — 5000+ pts", "20% + avantages exclusifs")
    ]

    var body: some View {
        ZStack {
            KameatColors.background.ignoresSafeArea()
            VStack(spacing: 0) {
                KameatHeader(title: "Programme Fidélité", onBack: { router.pop() })
                ScrollView {
                    VStack(spacing: 16) {
                        VStack(spacing: 4) {
                            Text("Vos points").font(KFont.bodyMedium).foregroundColor(KameatColors.textOnGold.opacity(0.8))
                            Text("\(auth.user?.loyaltyPoints ?? 0)").font(KFont.displaySmall.weight(.black)).foregroundColor(KameatColors.textOnGold)
                            Text("points AGAWA").font(KFont.bodySmall).foregroundColor(KameatColors.textOnGold.opacity(0.8))
                            Text("Palier : \(auth.user?.loyaltyTier ?? "Bronze")").font(KFont.labelLarge.weight(.bold)).foregroundColor(KameatColors.textOnGold)
                                .padding(.top, 8)
                        }
                        .frame(maxWidth: .infinity).padding(24)
                        .background(LinearGradient.gold).clipShape(RoundedRectangle(cornerRadius: 24))

                        Text("Niveaux de fidélité").font(KFont.titleMedium.weight(.bold))
                            .foregroundColor(KameatColors.textPrimary).frame(maxWidth: .infinity, alignment: .leading)
                        ForEach(Array(tiers.enumerated()), id: \.offset) { _, t in
                            HStack(spacing: 12) {
                                Text(t.0).font(.system(size: 28))
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(t.1).font(KFont.bodyMedium.weight(.bold)).foregroundColor(KameatColors.textPrimary)
                                }
                                Spacer()
                                Text(t.2).font(KFont.bodySmall.weight(.semibold)).foregroundColor(KameatColors.gold)
                                    .multilineTextAlignment(.trailing)
                            }
                            .padding(14).background(KameatColors.surface).clipShape(RoundedRectangle(cornerRadius: 12))
                        }
                    }.padding(16)
                }
            }
        }
    }
}

struct NotificationsView: View {
    @EnvironmentObject var router: AppRouter
    var body: some View {
        ZStack {
            KameatColors.background.ignoresSafeArea()
            VStack(spacing: 0) {
                KameatHeader(title: "Notifications 🔔", onBack: { router.pop() })
                Spacer()
                EmptyState(systemIcon: "bell", title: "Aucune notification",
                           subtitle: "Vous serez notifié de l'avancement de vos commandes")
                Spacer()
            }
        }
    }
}

struct AddressManagementView: View {
    @EnvironmentObject var router: AppRouter
    @EnvironmentObject var auth: AuthViewModel
    @State private var showForm = false

    var body: some View {
        ZStack {
            KameatColors.background.ignoresSafeArea()
            VStack(spacing: 0) {
                KameatHeader(title: "Mes adresses 📍", onBack: { router.pop() })
                let addresses = auth.user?.addresses ?? []
                if addresses.isEmpty {
                    Spacer()
                    EmptyState(systemIcon: "location", title: "Aucune adresse",
                               subtitle: "Ajoutez une adresse de livraison",
                               action: AnyView(
                                KameatButton(title: "Ajouter une adresse", systemIcon: "plus") { showForm = true }
                                    .padding(.horizontal, 40).padding(.top, 8)
                               ))
                    Spacer()
                } else {
                    ScrollView {
                        VStack(spacing: 12) {
                            ForEach(addresses) { address in
                                HStack {
                                    Image(systemName: "location.fill").foregroundColor(KameatColors.gold)
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(address.label.isEmpty ? "Adresse" : address.label)
                                            .font(KFont.bodyMedium.weight(.semibold)).foregroundColor(KameatColors.textPrimary)
                                        Text("\(address.street), \(address.postalCode) \(address.city)")
                                            .font(KFont.bodySmall).foregroundColor(KameatColors.textSecondary)
                                    }
                                    Spacer()
                                    if address.isDefault {
                                        Text("Par défaut").font(KFont.labelSmall).foregroundColor(KameatColors.gold)
                                    }
                                }
                                .padding(14).frame(maxWidth: .infinity, alignment: .leading)
                                .background(KameatColors.surface).clipShape(RoundedRectangle(cornerRadius: 12))
                            }
                            KameatButton(title: "Ajouter une adresse", systemIcon: "plus") { showForm = true }
                        }.padding(16)
                    }
                }
            }
        }
        .sheet(isPresented: $showForm) { AddressFormSheet().presentationDetents([.medium]) }
    }
}

// Formulaire d'ajout d'adresse (manquant côté Android — ajouté ici).
struct AddressFormSheet: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject var auth: AuthViewModel
    @State private var label = "Maison"
    @State private var street = ""
    @State private var postalCode = ""
    @State private var city = ""
    @State private var saving = false

    var body: some View {
        ZStack {
            KameatColors.surface.ignoresSafeArea()
            VStack(alignment: .leading, spacing: 14) {
                Text("Nouvelle adresse").font(KFont.titleLarge.weight(.bold)).foregroundColor(KameatColors.textPrimary)
                KameatTextField(label: "Libellé (Maison, Bureau...)", text: $label, systemIcon: "tag")
                KameatTextField(label: "Numéro et rue", text: $street, systemIcon: "house")
                HStack(spacing: 12) {
                    KameatTextField(label: "Code postal", text: $postalCode, keyboard: .numberPad)
                    KameatTextField(label: "Ville", text: $city)
                }
                KameatButton(title: "Enregistrer", isLoading: saving,
                             enabled: !street.isEmpty && !city.isEmpty) { save() }
                Spacer()
            }
            .padding(24)
        }
    }

    private func save() {
        guard let uid = auth.user?.id else { dismiss(); return }
        saving = true
        var address = UserAddress()
        address.id = UUID().uuidString
        address.label = label
        address.street = street
        address.postalCode = postalCode
        address.city = city
        address.country = "France"
        address.isDefault = (auth.user?.addresses.isEmpty ?? true)
        var addresses = auth.user?.addresses ?? []
        addresses.append(address)
        Task {
            if let encoded = try? addresses.map({ try Firestore.Encoder().encode($0) }) {
                _ = await AuthRepository.shared.updateUser(uid, ["addresses": encoded])
            }
            saving = false
            dismiss()
        }
    }
}
