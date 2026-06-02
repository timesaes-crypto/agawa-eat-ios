import SwiftUI

// ════════════════════════════════════════════════════════════════════════════
//  Composants réutilisables — port de KameatComponents.kt
// ════════════════════════════════════════════════════════════════════════════

// ── RemoteImage (équivalent Coil AsyncImage) ────────────────────────────────────
struct RemoteImage: View {
    let url: String
    var fallbackSystemName: String = "fork.knife"

    var body: some View {
        if let u = URL(string: url), !url.isEmpty {
            AsyncImage(url: u) { phase in
                switch phase {
                case .success(let img): img.resizable().scaledToFill()
                case .empty: placeholder.overlay(ProgressView().tint(KameatColors.gold))
                default: placeholder
                }
            }
        } else {
            placeholder
        }
    }

    private var placeholder: some View {
        ZStack {
            KameatColors.surfaceVariant
            Image(systemName: fallbackSystemName)
                .font(.system(size: 28))
                .foregroundColor(KameatColors.gold.opacity(0.5))
        }
    }
}

// ── KameatButton (bouton or premium) ────────────────────────────────────────────
struct KameatButton: View {
    let title: String
    var isLoading = false
    var enabled = true
    var systemIcon: String? = nil
    let action: () -> Void

    var body: some View {
        Button(action: { if enabled && !isLoading { action() } }) {
            ZStack {
                Group {
                    if enabled && !isLoading {
                        LinearGradient.gold
                    } else {
                        KameatColors.surfaceVariant
                    }
                }
                .clipShape(RoundedRectangle(cornerRadius: 16))

                if isLoading {
                    ProgressView().tint(KameatColors.textOnGold)
                } else {
                    HStack(spacing: 8) {
                        if let systemIcon { Image(systemName: systemIcon) }
                        Text(title).font(KFont.labelLarge.weight(.bold))
                    }
                    .foregroundColor(KameatColors.textOnGold)
                }
            }
            .frame(height: 54)
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(.plain)
        .disabled(!enabled || isLoading)
    }
}

struct KameatOutlinedButton: View {
    let title: String
    var systemIcon: String? = nil
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                if let systemIcon { Image(systemName: systemIcon) }
                Text(title).font(KFont.labelLarge)
            }
            .foregroundColor(KameatColors.gold)
            .frame(height: 54)
            .frame(maxWidth: .infinity)
            .overlay(RoundedRectangle(cornerRadius: 16).stroke(KameatColors.gold, lineWidth: 1.5))
        }
        .buttonStyle(.plain)
    }
}

// ── KameatTextField ─────────────────────────────────────────────────────────────
struct KameatTextField: View {
    let label: String
    @Binding var text: String
    var systemIcon: String? = nil
    var isSecure = false
    var keyboard: UIKeyboardType = .default
    var errorMessage: String? = nil

    @FocusState private var focused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 12) {
                if let systemIcon {
                    Image(systemName: systemIcon)
                        .foregroundColor(text.isEmpty ? KameatColors.textTertiary : KameatColors.gold)
                }
                Group {
                    if isSecure {
                        SecureField("", text: $text, prompt: Text(label).foregroundColor(KameatColors.textTertiary))
                    } else {
                        TextField("", text: $text, prompt: Text(label).foregroundColor(KameatColors.textTertiary))
                    }
                }
                .foregroundColor(KameatColors.textPrimary)
                .keyboardType(keyboard)
                .focused($focused)
            }
            .padding(.horizontal, 16)
            .frame(height: 54)
            .background(focused ? KameatColors.surfaceVariant : KameatColors.surface)
            .clipShape(RoundedRectangle(cornerRadius: 14))
            .overlay(
                RoundedRectangle(cornerRadius: 14)
                    .stroke(errorMessage != nil ? KameatColors.error
                            : (focused ? KameatColors.gold : KameatColors.divider), lineWidth: 1)
            )
            if let errorMessage {
                Text(errorMessage).font(KFont.bodySmall).foregroundColor(KameatColors.error)
                    .padding(.leading, 16)
            }
        }
    }
}

// ── Section Header ──────────────────────────────────────────────────────────────
struct SectionHeader: View {
    let title: String
    var actionText: String? = nil
    var onAction: (() -> Void)? = nil

    var body: some View {
        HStack {
            Text(title).font(KFont.titleMedium).foregroundColor(KameatColors.textPrimary)
            Spacer()
            if let actionText, let onAction {
                Button(actionText, action: onAction)
                    .font(KFont.labelMedium).foregroundColor(KameatColors.gold)
            }
        }
        .padding(.horizontal, 16).padding(.vertical, 12)
    }
}

// ── Star Rating ─────────────────────────────────────────────────────────────────
struct StarRating: View {
    let rating: Double
    var maxStars = 5
    var size: CGFloat = 16

    var body: some View {
        HStack(spacing: 2) {
            ForEach(0..<maxStars, id: \.self) { i in
                Image(systemName: Double(i) < rating.rounded() ? "star.fill" : "star")
                    .font(.system(size: size))
                    .foregroundColor(Double(i) < rating.rounded() ? KameatColors.gold : KameatColors.textTertiary)
            }
        }
    }
}

// ── Order Status Badge ──────────────────────────────────────────────────────────
struct OrderStatusBadge: View {
    let status: OrderStatus

    private var info: (Color, String) {
        switch status {
        case .PENDING:     return (KameatColors.warning, "En attente")
        case .CONFIRMED:   return (KameatColors.info, "Confirmée")
        case .PREPARING:   return (KameatColors.warning, "En préparation")
        case .READY:       return (KameatColors.success, "Prête")
        case .PICKED_UP:   return (KameatColors.info, "Récupérée")
        case .IN_DELIVERY: return (KameatColors.info, "En livraison")
        case .DELIVERED:   return (KameatColors.success, "Livrée")
        case .CANCELLED:   return (KameatColors.error, "Annulée")
        case .REFUNDED:    return (KameatColors.textSecondary, "Remboursée")
        }
    }

    var body: some View {
        Text(info.1).font(KFont.labelSmall.weight(.bold))
            .foregroundColor(info.0)
            .padding(.horizontal, 10).padding(.vertical, 4)
            .background(info.0.opacity(0.15))
            .clipShape(RoundedRectangle(cornerRadius: 8))
    }
}

// ── Info Row ────────────────────────────────────────────────────────────────────
struct InfoRow: View {
    let systemIcon: String
    let label: String
    let value: String

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: systemIcon).foregroundColor(KameatColors.gold).frame(width: 20)
            VStack(alignment: .leading, spacing: 2) {
                Text(label).font(KFont.bodySmall).foregroundColor(KameatColors.textTertiary)
                Text(value).font(KFont.bodyMedium).foregroundColor(KameatColors.textPrimary)
            }
            Spacer()
        }
    }
}

// ── Cuisine Filter Chip ─────────────────────────────────────────────────────────
struct CuisineFilterChip: View {
    let label: String
    let emoji: String
    let selected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text("\(emoji) \(label)")
                .font(KFont.labelMedium.weight(selected ? .bold : .regular))
                .foregroundColor(selected ? KameatColors.textOnGold : KameatColors.textSecondary)
                .padding(.horizontal, 14).padding(.vertical, 9)
                .background(selected ? KameatColors.gold : KameatColors.surfaceVariant)
                .clipShape(Capsule())
                .overlay(Capsule().stroke(selected ? .clear : KameatColors.divider, lineWidth: 1))
        }
        .buttonStyle(.plain)
    }
}

// ── Empty State ─────────────────────────────────────────────────────────────────
struct EmptyState: View {
    let systemIcon: String
    let title: String
    let subtitle: String
    var action: AnyView? = nil

    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: systemIcon).font(.system(size: 56))
                .foregroundColor(KameatColors.gold.opacity(0.5))
            Text(title).font(KFont.titleMedium).foregroundColor(KameatColors.textPrimary)
            Text(subtitle).font(KFont.bodyMedium).foregroundColor(KameatColors.textSecondary)
                .multilineTextAlignment(.center)
            action
        }
        .frame(maxWidth: .infinity)
        .padding(32)
    }
}

// ── Restaurant Card ─────────────────────────────────────────────────────────────
struct RestaurantCard: View {
    let restaurant: Restaurant
    let onClick: () -> Void

    var body: some View {
        Button(action: onClick) {
            RemoteImage(url: restaurant.coverImageUrl)
                .frame(maxWidth: .infinity).frame(height: 220).clipped()
                .overlay { LinearGradient.darkScrim }
                .overlay(alignment: .top) {
                    HStack(alignment: .top) {
                        if restaurant.isLiveNow { liveBadge } else if restaurant.isFeatured { featuredBadge }
                        Spacer()
                        Text("\(restaurant.averageDeliveryTime) min")
                            .font(KFont.labelSmall).foregroundColor(.white)
                            .padding(.horizontal, 10).padding(.vertical, 4)
                            .background(KameatColors.overlay).clipShape(RoundedRectangle(cornerRadius: 8))
                    }
                    .padding(12)
                }
                .overlay(alignment: .bottomLeading) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(restaurant.name).font(KFont.titleMedium.weight(.bold))
                            .foregroundColor(.white).lineLimit(1)
                        HStack(spacing: 8) {
                            HStack(spacing: 2) {
                                Image(systemName: "star.fill").font(.system(size: 12)).foregroundColor(KameatColors.gold)
                                Text(restaurant.averageRating.asRating).font(KFont.bodySmall.weight(.semibold))
                                    .foregroundColor(KameatColors.gold)
                            }
                            Text("•").foregroundColor(KameatColors.textTertiary)
                            Text(restaurant.deliveryFee == 0 ? "Livraison gratuite" : "Livraison \(restaurant.deliveryFee.asPrice)")
                                .font(KFont.bodySmall).foregroundColor(KameatColors.textSecondary)
                            if let cuisine = restaurant.cuisineTypes.first {
                                Text("•").foregroundColor(KameatColors.textTertiary)
                                Text(cuisine.displayName).font(KFont.bodySmall)
                                    .foregroundColor(KameatColors.textSecondary).lineLimit(1)
                            }
                        }
                    }
                    .padding(14)
                }
                .frame(height: 220)
                .background(KameatColors.card)
                .clipShape(RoundedRectangle(cornerRadius: 20))
        }
        .buttonStyle(.plain)
    }

    private var liveBadge: some View {
        HStack(spacing: 4) {
            Circle().fill(.white).frame(width: 6, height: 6)
            Text("LIVE").font(KFont.labelSmall.weight(.bold)).foregroundColor(.white)
        }
        .padding(.horizontal, 10).padding(.vertical, 4)
        .background(KameatColors.error).clipShape(RoundedRectangle(cornerRadius: 8))
    }

    private var featuredBadge: some View {
        Text("★ VEDETTE").font(KFont.labelSmall.weight(.bold)).foregroundColor(KameatColors.textOnGold)
            .padding(.horizontal, 10).padding(.vertical, 4)
            .background(LinearGradient.gold).clipShape(RoundedRectangle(cornerRadius: 8))
    }
}

// ── Food Item Card ──────────────────────────────────────────────────────────────
struct FoodItemCard: View {
    let item: MenuItem
    let onAddToCart: () -> Void
    var onClick: () -> Void = {}

    var body: some View {
        Button(action: onClick) {
            HStack(spacing: 0) {
                ZStack(alignment: .topLeading) {
                    RemoteImage(url: item.imageUrl).frame(width: 120, height: 120).clipped()
                    if item.isPopular {
                        Text("Populaire").font(KFont.labelSmall.weight(.bold))
                            .foregroundColor(KameatColors.textOnGold)
                            .padding(.horizontal, 6).padding(.vertical, 2)
                            .background(KameatColors.gold).clipShape(RoundedRectangle(cornerRadius: 4))
                            .padding(6)
                    }
                }
                VStack(alignment: .leading, spacing: 6) {
                    Text(item.name).font(KFont.titleSmall.weight(.semibold))
                        .foregroundColor(KameatColors.textPrimary).lineLimit(1)
                    Text(item.description).font(KFont.bodySmall)
                        .foregroundColor(KameatColors.textSecondary).lineLimit(2)
                    Spacer(minLength: 0)
                    HStack {
                        VStack(alignment: .leading, spacing: 0) {
                            if let discounted = item.discountedPrice {
                                Text(item.price.asPrice).font(KFont.bodySmall)
                                    .foregroundColor(KameatColors.textTertiary).strikethrough()
                                Text(discounted.asPrice).font(KFont.titleSmall.weight(.bold))
                                    .foregroundColor(KameatColors.gold)
                            } else {
                                Text(item.price.asPrice).font(KFont.titleSmall.weight(.bold))
                                    .foregroundColor(KameatColors.gold)
                            }
                        }
                        Spacer()
                        Button(action: onAddToCart) {
                            Image(systemName: "plus").font(.system(size: 18, weight: .bold))
                                .foregroundColor(KameatColors.textOnGold)
                                .frame(width: 36, height: 36)
                                .background(KameatColors.gold).clipShape(Circle())
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(12)
            }
            .frame(height: 120)
            .background(KameatColors.card)
            .clipShape(RoundedRectangle(cornerRadius: 16))
        }
        .buttonStyle(.plain)
    }
}

// ── Shimmer placeholder ─────────────────────────────────────────────────────────
struct ShimmerCard: View {
    @State private var phase: CGFloat = -1
    var height: CGFloat = 220
    var body: some View {
        RoundedRectangle(cornerRadius: 20)
            .fill(KameatColors.surfaceVariant)
            .frame(height: height)
            .overlay(
                LinearGradient(colors: [.clear, KameatColors.cardElevated.opacity(0.6), .clear],
                               startPoint: .leading, endPoint: .trailing)
                    .offset(x: phase * 300)
                    .clipShape(RoundedRectangle(cornerRadius: 20))
            )
            .onAppear {
                withAnimation(.linear(duration: 1.3).repeatForever(autoreverses: false)) { phase = 2 }
            }
    }
}

// ── Carte sombre générique ──────────────────────────────────────────────────────
struct DarkCard<Content: View>: View {
    var padding: CGFloat = 16
    @ViewBuilder let content: () -> Content
    var body: some View {
        content()
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(KameatColors.card)
            .clipShape(RoundedRectangle(cornerRadius: 16))
    }
}
