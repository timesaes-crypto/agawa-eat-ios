import SwiftUI

// Port de RestaurantDetailScreen.kt
struct RestaurantDetailView: View {
    let restaurantId: String
    @EnvironmentObject var router: AppRouter
    @EnvironmentObject var cart: CartViewModel
    @StateObject private var vm = RestaurantViewModel()

    @State private var sheetItem: MenuItem?
    @State private var isFavorite = false

    var body: some View {
        ZStack(alignment: .bottom) {
            KameatColors.background.ignoresSafeArea()
            if let restaurant = vm.restaurant {
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 0) {
                        header(restaurant)
                        info(restaurant)
                        Divider().background(KameatColors.divider)

                        if !vm.menuCategories.isEmpty {
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 8) {
                                    ForEach(vm.menuCategories) { cat in
                                        Button { vm.setSelectedCategory(cat.id) } label: {
                                            Text(cat.name)
                                                .font(KFont.titleSmall.weight(vm.selectedCategory == cat.id ? .bold : .regular))
                                                .foregroundColor(vm.selectedCategory == cat.id ? KameatColors.gold : KameatColors.textSecondary)
                                                .padding(.vertical, 8)
                                                .overlay(alignment: .bottom) {
                                                    if vm.selectedCategory == cat.id {
                                                        Rectangle().fill(KameatColors.gold).frame(height: 2)
                                                    }
                                                }
                                        }
                                    }
                                }.padding(.horizontal, 16)
                            }
                        }

                        let items = vm.filteredMenuItems
                        if items.isEmpty {
                            EmptyState(systemIcon: "menucard", title: "Aucun plat disponible",
                                       subtitle: "Cette catégorie est vide pour le moment")
                        } else {
                            ForEach(items) { item in
                                FoodItemCard(item: item, onAddToCart: { sheetItem = item }, onClick: { sheetItem = item })
                                    .padding(.horizontal, 16).padding(.vertical, 6)
                            }
                        }

                        if !vm.reviews.isEmpty {
                            Divider().background(KameatColors.divider).padding(.top, 8)
                            SectionHeader(title: "Avis clients")
                            ForEach(vm.reviews.prefix(5).map { $0 }) { review in
                                reviewCard(review)
                            }
                        }
                        Spacer().frame(height: 90)
                    }
                }
            } else {
                ProgressView().tint(KameatColors.gold).frame(maxWidth: .infinity, maxHeight: .infinity)
            }

            if cart.itemCount > 0 {
                Button { router.push(.cart) } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "cart")
                        Text("Voir mon panier (\(cart.itemCount))").font(KFont.labelLarge.weight(.bold))
                    }
                    .foregroundColor(KameatColors.textOnGold)
                    .frame(maxWidth: .infinity).frame(height: 54)
                    .background(LinearGradient.gold).clipShape(RoundedRectangle(cornerRadius: 16))
                }
                .buttonStyle(.plain).padding(.horizontal, 32).padding(.bottom, 24)
            }
        }
        .task { vm.loadRestaurantForClient(restaurantId) }
        .sheet(item: $sheetItem) { item in
            AddToCartSheet(item: item) { cartItem in
                cart.addItem(cartItem)
                sheetItem = nil
            }
            .presentationDetents([.medium, .large])
        }
        .alert("Nouveau restaurant ?", isPresented: $cart.showRestaurantConflictDialog) {
            Button("Oui, vider le panier", role: .destructive) { cart.confirmRestaurantSwitch() }
            Button("Annuler", role: .cancel) { cart.dismissConflictDialog() }
        } message: {
            Text("Votre panier contient des articles d'un autre restaurant. Voulez-vous vider le panier et continuer ?")
        }
    }

    // ── Header ──────────────────────────────────────────────────────────────────
    private func header(_ r: Restaurant) -> some View {
        ZStack(alignment: .top) {
            RemoteImage(url: r.coverImageUrl).frame(height: 250).frame(maxWidth: .infinity).clipped()
            LinearGradient.darkScrim.frame(height: 250)
            HStack {
                Button { router.pop() } label: {
                    Image(systemName: "chevron.left").foregroundColor(.white)
                        .frame(width: 40, height: 40).background(KameatColors.overlay).clipShape(Circle())
                }
                Spacer()
                Button { isFavorite.toggle() } label: {
                    Image(systemName: isFavorite ? "heart.fill" : "heart")
                        .foregroundColor(isFavorite ? KameatColors.error : .white)
                        .frame(width: 40, height: 40).background(KameatColors.overlay).clipShape(Circle())
                }
                ShareLink(item: "Découvre \(r.name) sur AGAWA EAT ! 🍽️\n\(r.shortDescription)") {
                    Image(systemName: "square.and.arrow.up").foregroundColor(.white)
                        .frame(width: 40, height: 40).background(KameatColors.overlay).clipShape(Circle())
                }
            }
            .padding(16)
        }
        .frame(height: 250)
        .overlay(alignment: .bottomLeading) {
            RemoteImage(url: r.logoUrl, fallbackSystemName: "storefront")
                .frame(width: 64, height: 64).clipShape(RoundedRectangle(cornerRadius: 12))
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(KameatColors.gold, lineWidth: 2))
                .padding(16)
        }
    }

    private func info(_ r: Restaurant) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                Text(r.name).font(KFont.headlineSmall.weight(.black)).foregroundColor(KameatColors.textPrimary)
                if r.isVerified { Image(systemName: "checkmark.seal.fill").foregroundColor(KameatColors.gold) }
                Spacer()
            }
            Text(r.shortDescription).font(KFont.bodyMedium).foregroundColor(KameatColors.textSecondary)
            HStack(spacing: 16) {
                statChip("⭐", r.averageRating.asRating, "(\(r.totalReviews))")
                statChip("🕐", "\(r.averageDeliveryTime)", "min")
                statChip("🛵", r.deliveryFee == 0 ? "Gratuit" : r.deliveryFee.asPrice, "livraison")
                statChip("📦", String(format: "%.0f€", r.minimumOrder), "minimum")
            }
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(r.cuisineTypes, id: \.self) { cuisine in
                        Text(cuisine.displayName).font(KFont.labelSmall).foregroundColor(KameatColors.gold)
                            .padding(.horizontal, 10).padding(.vertical, 4)
                            .background(KameatColors.goldSubtle).clipShape(RoundedRectangle(cornerRadius: 8))
                    }
                }
            }
        }
        .padding(16)
    }

    private func statChip(_ icon: String, _ value: String, _ label: String) -> some View {
        VStack(spacing: 2) {
            Text(icon).font(.system(size: 18))
            Text(value).font(KFont.bodySmall.weight(.bold)).foregroundColor(KameatColors.textPrimary)
            Text(label).font(KFont.labelSmall).foregroundColor(KameatColors.textTertiary)
        }
    }

    private func reviewCard(_ review: Review) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                ZStack {
                    Circle().fill(KameatColors.goldSubtle).frame(width: 36, height: 36)
                    Text(String(review.clientName.prefix(1)).uppercased())
                        .font(KFont.bodyMedium.weight(.bold)).foregroundColor(KameatColors.gold)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text(review.clientName).font(KFont.bodySmall.weight(.semibold)).foregroundColor(KameatColors.textPrimary)
                    StarRating(rating: review.foodRating, size: 12)
                }
                Spacer()
            }
            Text(review.comment).font(KFont.bodySmall).foregroundColor(KameatColors.textSecondary)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(KameatColors.surface).clipShape(RoundedRectangle(cornerRadius: 12))
        .padding(.horizontal, 16).padding(.vertical, 4)
    }
}

// ── Feuille d'ajout au panier (ModalBottomSheet équivalent) ─────────────────────
struct AddToCartSheet: View {
    let item: MenuItem
    let onAddToCart: (CartItem) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var quantity = 1
    @State private var instructions = ""

    private var price: Double { item.discountedPrice ?? item.price }

    var body: some View {
        ZStack {
            KameatColors.surface.ignoresSafeArea()
            VStack(alignment: .leading, spacing: 16) {
                Text(item.name).font(KFont.titleLarge.weight(.bold)).foregroundColor(KameatColors.textPrimary)
                Text(item.description).font(KFont.bodyMedium).foregroundColor(KameatColors.textSecondary)

                HStack {
                    Text("Quantité").font(KFont.bodyMedium).foregroundColor(KameatColors.textPrimary)
                    Spacer()
                    HStack(spacing: 16) {
                        Button { if quantity > 1 { quantity -= 1 } } label: {
                            Image(systemName: "minus").foregroundColor(KameatColors.textPrimary)
                                .frame(width: 36, height: 36).background(KameatColors.surfaceVariant).clipShape(Circle())
                        }
                        Text("\(quantity)").font(KFont.titleMedium.weight(.bold)).foregroundColor(KameatColors.textPrimary)
                        Button { quantity += 1 } label: {
                            Image(systemName: "plus").foregroundColor(KameatColors.textOnGold)
                                .frame(width: 36, height: 36).background(KameatColors.gold).clipShape(Circle())
                        }
                    }
                }

                KameatTextField(label: "Instructions spéciales (optionnel)", text: $instructions, systemIcon: "pencil")

                KameatButton(title: "Ajouter  •  \((price * Double(quantity)).asPrice)", systemIcon: "cart") {
                    var cartItem = CartItem()
                    cartItem.id = UUID().uuidString
                    cartItem.menuItemId = item.id ?? ""
                    cartItem.restaurantId = item.restaurantId
                    cartItem.name = item.name
                    cartItem.imageUrl = item.imageUrl
                    cartItem.unitPrice = price
                    cartItem.quantity = quantity
                    cartItem.specialInstructions = instructions
                    onAddToCart(cartItem)
                    dismiss()
                }
                Spacer()
            }
            .padding(24)
        }
    }
}
