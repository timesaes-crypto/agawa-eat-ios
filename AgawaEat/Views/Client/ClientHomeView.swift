import SwiftUI

// Port de ClientHomeScreen.kt
struct ClientHomeView: View {
    @EnvironmentObject var router: AppRouter
    @EnvironmentObject var cart: CartViewModel
    @StateObject private var home = HomeViewModel()

    private let cuisines: [(CuisineType?, String, String)] = [
        (nil, "🍴", "Tout"),
        (.SENEGALAIS, "🇸🇳", "Sénégal"),
        (.IVOIRIEN, "🇨🇮", "Côte d'Ivoire"),
        (.CAMEROUNAIS, "🇨🇲", "Cameroun"),
        (.GUADELOUPEEN, "🏝️", "Guadeloupe"),
        (.MARTINIQUAIS, "🏝️", "Martinique"),
        (.HAITIEN, "🇭🇹", "Haïti"),
        (.NIGERIEN, "🇳🇬", "Nigeria"),
        (.AFRO_LATINO_BRESILIEN, "🇧🇷", "Brésil"),
        (.STREET_FOOD, "🍢", "Street Food"),
        (.FUSION_AFRO, "✨", "Fusion")
    ]

    var body: some View {
        ZStack(alignment: .bottom) {
            KameatColors.background.ignoresSafeArea()
            ScrollView {
                LazyVStack(spacing: 0) {
                    topBar
                    heroBanner
                    cuisineRow

                    if !home.liveRestaurants.isEmpty {
                        SectionHeader(title: "🔴 En direct maintenant", actionText: "Tout voir", onAction: {})
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 12) {
                                ForEach(home.liveRestaurants) { r in
                                    liveCard(r).onTapGesture { router.push(.restaurantDetail(id: r.id ?? "")) }
                                }
                            }.padding(.horizontal, 16)
                        }
                    }

                    if !home.featuredRestaurants.isEmpty {
                        SectionHeader(title: "⭐ Restaurants vedettes")
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 14) {
                                ForEach(home.featuredRestaurants) { r in
                                    RestaurantCard(restaurant: r) { router.push(.restaurantDetail(id: r.id ?? "")) }
                                        .frame(width: 300)
                                }
                            }.padding(.horizontal, 16)
                        }
                    }

                    SectionHeader(title: home.isSearching ? "Résultats de recherche" : "Restaurants près de vous")

                    if home.isLoading {
                        ForEach(0..<3, id: \.self) { _ in
                            ShimmerCard().padding(.horizontal, 16).padding(.bottom, 14)
                        }
                    } else if home.filteredRestaurants.isEmpty {
                        EmptyState(systemIcon: "magnifyingglass",
                                   title: "Aucun restaurant trouvé",
                                   subtitle: "Essayez d'autres filtres ou une autre localisation")
                    } else {
                        ForEach(home.filteredRestaurants) { r in
                            RestaurantCard(restaurant: r) { router.push(.restaurantDetail(id: r.id ?? "")) }
                                .padding(.horizontal, 16).padding(.bottom, 14)
                        }
                    }
                    Spacer().frame(height: 90)
                }
            }
            bottomNav
        }
        .task {
            // Améliore la ville affichée si la localisation est déjà autorisée.
            if let loc = await LocationManager.shared.currentLocation() {
                let city = await LocationManager.shared.city(latitude: loc.0, longitude: loc.1) ?? home.userCity
                home.updateLocation(lat: loc.0, lng: loc.1, city: city)
            }
        }
    }

    // ── Top bar ─────────────────────────────────────────────────────────────────
    private var topBar: some View {
        VStack(spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 4) {
                        Image(systemName: "location.fill").font(.system(size: 12)).foregroundColor(KameatColors.gold)
                        Text("Livraison à").font(KFont.bodySmall).foregroundColor(KameatColors.textSecondary)
                    }
                    Text(home.userCity).font(KFont.titleMedium.weight(.bold)).foregroundColor(KameatColors.textPrimary)
                }
                Spacer()
                Text("AGAWA EAT").font(KFont.titleLarge.weight(.black)).tracking(2).foregroundColor(KameatColors.gold)
                Spacer()
                Button { router.push(.notifications) } label: {
                    Image(systemName: "bell").foregroundColor(KameatColors.textSecondary)
                }
                cartButton
            }
            Button { router.push(.search) } label: {
                HStack(spacing: 12) {
                    Image(systemName: "magnifyingglass").foregroundColor(KameatColors.gold)
                    Text("Rechercher un plat ou restaurant...").font(KFont.bodyMedium)
                        .foregroundColor(KameatColors.textTertiary)
                    Spacer()
                }
                .padding(.horizontal, 16).padding(.vertical, 14)
                .background(KameatColors.surfaceVariant).clipShape(RoundedRectangle(cornerRadius: 16))
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 16).padding(.top, 8).padding(.bottom, 8)
    }

    private var cartButton: some View {
        Button { router.push(.cart) } label: {
            ZStack(alignment: .topTrailing) {
                Image(systemName: "cart").foregroundColor(KameatColors.gold).padding(6)
                if cart.itemCount > 0 {
                    Text("\(cart.itemCount)").font(.system(size: 10, weight: .bold)).foregroundColor(.white)
                        .frame(minWidth: 16, minHeight: 16).background(KameatColors.error).clipShape(Circle())
                }
            }
        }
    }

    // ── Hero ────────────────────────────────────────────────────────────────────
    private var heroBanner: some View {
        ZStack {
            LinearGradient(colors: [Color(hex: 0x1A0D00), Color(hex: 0x2D1A00), Color(hex: 0x1A0D00)],
                           startPoint: .leading, endPoint: .trailing)
            RadialGradient(colors: [KameatColors.goldSubtle, .clear], center: .leading, startRadius: 0, endRadius: 300)
            HStack {
                VStack(alignment: .leading, spacing: 8) {
                    Text("L'Afrique & les\nCaraïbes chez vous")
                        .font(KFont.titleLarge.weight(.black)).foregroundColor(.white)
                    Text("Commander maintenant").font(KFont.labelMedium.weight(.bold))
                        .foregroundColor(KameatColors.textOnGold)
                        .padding(.horizontal, 12).padding(.vertical, 6)
                        .background(KameatColors.gold).clipShape(RoundedRectangle(cornerRadius: 8))
                }
                Spacer()
                Text("🍽️").font(.system(size: 64))
            }
            .padding(20)
        }
        .frame(height: 160).clipShape(RoundedRectangle(cornerRadius: 24))
        .padding(.horizontal, 16).padding(.vertical, 8)
    }

    private var cuisineRow: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(Array(cuisines.enumerated()), id: \.offset) { _, c in
                    CuisineFilterChip(label: c.2, emoji: c.1, selected: home.selectedCuisine == c.0) {
                        home.filterByCuisine(c.0)
                    }
                }
            }.padding(.horizontal, 16).padding(.vertical, 8)
        }
    }

    private func liveCard(_ r: Restaurant) -> some View {
        ZStack(alignment: .bottomLeading) {
            RemoteImage(url: r.coverImageUrl).frame(width: 180, height: 140).clipped()
            LinearGradient.darkScrim
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 4) {
                    Circle().fill(KameatColors.error).frame(width: 6, height: 6)
                    Text("LIVE").font(KFont.labelSmall.weight(.bold)).foregroundColor(.white)
                }
                Text(r.name).font(KFont.bodySmall.weight(.semibold)).foregroundColor(.white).lineLimit(1)
            }.padding(10)
        }
        .frame(width: 180, height: 140).background(KameatColors.card)
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    // ── Bottom nav ──────────────────────────────────────────────────────────────
    private var bottomNav: some View {
        HStack {
            navItem("house.fill", "Accueil", active: true) {}
            navItem("magnifyingglass", "Recherche") { router.push(.search) }
            navItem("bag.fill", "Commandes") { router.push(.orderHistory) }
            navItem("heart", "Favoris") { router.push(.favorites) }
            navItem("person.fill", "Profil") { router.push(.clientProfile) }
        }
        .padding(.top, 10).padding(.bottom, 24).padding(.horizontal, 8)
        .background(KameatColors.surface.ignoresSafeArea(edges: .bottom))
    }

    private func navItem(_ icon: String, _ label: String, active: Bool = false, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 4) {
                Image(systemName: icon).font(.system(size: 20))
                Text(label).font(KFont.labelSmall)
            }
            .foregroundColor(active ? KameatColors.gold : KameatColors.textTertiary)
            .frame(maxWidth: .infinity)
        }
    }
}
