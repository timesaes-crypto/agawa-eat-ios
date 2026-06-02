import SwiftUI

// ════════════════════════════════════════════════════════════════════════════
//  Port de CartCheckoutScreens.kt — Panier + Checkout
// ════════════════════════════════════════════════════════════════════════════

struct CartView: View {
    @EnvironmentObject var router: AppRouter
    @EnvironmentObject var cart: CartViewModel
    @EnvironmentObject var auth: AuthViewModel

    @State private var promoCode = ""
    @State private var validating = false
    @State private var toast: String?

    var body: some View {
        ZStack {
            KameatColors.background.ignoresSafeArea()
            VStack(spacing: 0) {
                KameatHeader(title: "Mon Panier 🛒", onBack: { router.pop() })
                if cart.items.isEmpty {
                    Spacer()
                    EmptyState(systemIcon: "cart", title: "Votre panier est vide",
                               subtitle: "Ajoutez des plats depuis un restaurant")
                    Spacer()
                } else {
                    ScrollView {
                        VStack(spacing: 12) {
                            if let r = cart.restaurant {
                                Button { router.push(.restaurantDetail(id: r.id ?? "")) } label: {
                                    HStack(spacing: 12) {
                                        Image(systemName: "fork.knife").foregroundColor(KameatColors.gold)
                                        Text(r.name).font(KFont.bodyMedium.weight(.semibold)).foregroundColor(KameatColors.textPrimary)
                                        Spacer()
                                        Image(systemName: "chevron.right").foregroundColor(KameatColors.textTertiary)
                                    }
                                    .padding(12).background(KameatColors.surface).clipShape(RoundedRectangle(cornerRadius: 12))
                                }
                                .buttonStyle(.plain)
                            }

                            ForEach(cart.items) { item in cartRow(item) }

                            Divider().background(KameatColors.divider)
                            HStack(spacing: 8) {
                                KameatTextField(label: "Code promo", text: $promoCode)
                                Button {
                                    validating = true
                                    cart.validateAndApplyPromo(promoCode) { success, message in
                                        validating = false; toast = message
                                        if success { promoCode = "" }
                                    }
                                } label: {
                                    Group {
                                        if validating { ProgressView().tint(KameatColors.textOnGold) }
                                        else { Text("Appliquer").font(KFont.labelMedium.weight(.bold)) }
                                    }
                                    .foregroundColor(KameatColors.textOnGold)
                                    .frame(height: 54).padding(.horizontal, 16)
                                    .background(KameatColors.gold).clipShape(RoundedRectangle(cornerRadius: 12))
                                }
                                .disabled(promoCode.isEmpty || validating)
                            }
                            if let promo = cart.appliedPromo {
                                Text("✓ Code \(promo.code) appliqué").font(KFont.bodySmall).foregroundColor(KameatColors.success)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                            }

                            OrderSummaryCard(subtotal: cart.subtotal, deliveryFee: cart.deliveryFee,
                                             serviceFee: cart.serviceFee, discount: cart.discount, total: cart.total)
                        }
                        .padding(16)
                    }

                    KameatButton(title: "Commander — \(cart.total.asPrice)", systemIcon: "arrow.right",
                                 enabled: !cart.items.isEmpty) {
                        // 1ère commande non authentifiée → onboarding (GPS+SMS+Google).
                        if auth.loggedIn { router.push(.checkout) } else { router.push(.clientOnboarding) }
                    }
                    .padding(16)
                }
            }
        }
        .overlay(alignment: .bottom) { ToastView(message: $toast) }
    }

    private func cartRow(_ item: CartItem) -> some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(item.name).font(KFont.bodyMedium.weight(.semibold)).foregroundColor(KameatColors.textPrimary)
                if !item.selectedOptions.isEmpty {
                    Text(item.selectedOptions.map { $0.optionName }.joined(separator: ", "))
                        .font(KFont.bodySmall).foregroundColor(KameatColors.textTertiary)
                }
                Text("\(item.unitPrice.asPrice) / unité").font(KFont.bodySmall).foregroundColor(KameatColors.textSecondary)
            }
            Spacer()
            HStack(spacing: 12) {
                Button { cart.updateQuantity(item.id, item.quantity - 1) } label: {
                    Image(systemName: "minus").font(.system(size: 14)).foregroundColor(KameatColors.textPrimary)
                        .frame(width: 32, height: 32).background(KameatColors.surfaceVariant).clipShape(Circle())
                }
                Text("\(item.quantity)").font(KFont.bodyMedium.weight(.bold)).foregroundColor(KameatColors.textPrimary)
                Button { cart.updateQuantity(item.id, item.quantity + 1) } label: {
                    Image(systemName: "plus").font(.system(size: 14)).foregroundColor(KameatColors.textOnGold)
                        .frame(width: 32, height: 32).background(KameatColors.gold).clipShape(Circle())
                }
            }
            Text((item.unitPrice * Double(item.quantity)).asPrice).font(KFont.bodyMedium.weight(.bold))
                .foregroundColor(KameatColors.gold)
            Button { cart.removeItem(item.id) } label: {
                Image(systemName: "xmark").font(.system(size: 14)).foregroundColor(KameatColors.error)
            }
        }
        .padding(12).background(KameatColors.surface).clipShape(RoundedRectangle(cornerRadius: 14))
    }
}

// ── Order summary card ──────────────────────────────────────────────────────────
struct OrderSummaryCard: View {
    let subtotal: Double; let deliveryFee: Double; let serviceFee: Double
    let discount: Double; let total: Double

    var body: some View {
        VStack(spacing: 8) {
            Text("Récapitulatif").font(KFont.titleSmall.weight(.bold))
                .foregroundColor(KameatColors.textPrimary).frame(maxWidth: .infinity, alignment: .leading)
            Divider().background(KameatColors.divider)
            row("Sous-total", subtotal.asPrice)
            row("Livraison", deliveryFee.asPrice)
            row("Frais de service", serviceFee.asPrice)
            if discount > 0 { row("Réduction", "-\(discount.asPrice)", color: KameatColors.success) }
            Divider().background(KameatColors.divider)
            HStack {
                Text("Total").font(KFont.titleMedium.weight(.bold)).foregroundColor(KameatColors.textPrimary)
                Spacer()
                Text(total.asPrice).font(KFont.titleMedium.weight(.bold)).foregroundColor(KameatColors.gold)
            }
        }
        .padding(16).background(KameatColors.surface).clipShape(RoundedRectangle(cornerRadius: 16))
    }

    private func row(_ label: String, _ value: String, color: Color = KameatColors.textSecondary) -> some View {
        HStack {
            Text(label).font(KFont.bodyMedium).foregroundColor(KameatColors.textSecondary)
            Spacer()
            Text(value).font(KFont.bodyMedium.weight(.medium)).foregroundColor(color)
        }
    }
}

// ════════════════════════════════════════════════════════════════════════════
//  Checkout
// ════════════════════════════════════════════════════════════════════════════
struct CheckoutView: View {
    @EnvironmentObject var router: AppRouter
    @EnvironmentObject var cart: CartViewModel
    @EnvironmentObject var auth: AuthViewModel
    @StateObject private var order = OrderViewModel()

    @State private var selectedPayment: PaymentMethod = .CARD
    @State private var selectedAddress: UserAddress?
    @State private var mobilePhone = ""
    @State private var instructions = ""
    @State private var toast: String?

    private let franceMethods: [(PaymentMethod, String)] = [
        (.CARD, "💳 Carte bancaire"), (.PAYPAL, "🅿️ PayPal"),
        (.GOOGLE_PAY, "G Pay"), (.APPLE_PAY, "🍎 Apple Pay")
    ]
    private let africaMethods: [(PaymentMethod, String)] = [
        (.ORANGE_MONEY, "🟠 Orange Money"), (.WAVE, "🌊 Wave"), (.MTN_MONEY, "🟡 MTN"),
        (.MOOV_MONEY, "🔵 Moov"), (.FREE_MONEY, "🟢 Free Money"),
        (.AIRTEL_MONEY, "🔴 Airtel"), (.MPESA, "💚 M-Pesa")
    ]
    private let mobileMethods: Set<PaymentMethod> = [.ORANGE_MONEY, .WAVE, .MTN_MONEY, .MOOV_MONEY, .FREE_MONEY, .AIRTEL_MONEY, .MPESA]

    var body: some View {
        ZStack {
            KameatColors.background.ignoresSafeArea()
            VStack(spacing: 0) {
                KameatHeader(title: "Finaliser la commande", onBack: { router.pop() })
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        section("📍 Adresse de livraison") {
                            if let address = selectedAddress {
                                addressCard(address)
                            } else {
                                Text("Aucune adresse enregistrée. Ajoutez une adresse.")
                                    .font(KFont.bodyMedium).foregroundColor(KameatColors.warning)
                            }
                        }
                        section("💳 Moyen de paiement") { paymentSelector }
                        section("📝 Instructions spéciales") {
                            KameatTextField(label: "Allergies, préférences...", text: $instructions, systemIcon: "pencil")
                        }
                        OrderSummaryCard(subtotal: cart.subtotal, deliveryFee: cart.deliveryFee,
                                         serviceFee: cart.serviceFee, discount: cart.discount, total: cart.total)
                    }
                    .padding(16)
                }

                VStack(spacing: 8) {
                    if let error = order.error {
                        Text(error).font(KFont.bodySmall).foregroundColor(KameatColors.error)
                    }
                    KameatButton(title: "Confirmer la commande — \(cart.total.asPrice)",
                                 isLoading: order.isLoading,
                                 enabled: selectedAddress != nil && !cart.items.isEmpty) {
                        guard let user = auth.user, let restaurant = cart.restaurant, let address = selectedAddress else { return }
                        order.placeOrder(client: user, restaurant: restaurant, deliveryAddress: address,
                                         items: cart.items, paymentMethod: selectedPayment,
                                         subtotal: cart.subtotal, deliveryFee: cart.deliveryFee,
                                         serviceFee: cart.serviceFee, discount: cart.discount,
                                         specialInstructions: instructions, mobileMoneyPhone: mobilePhone)
                    }
                }
                .padding(16)
            }
        }
        .overlay(alignment: .bottom) { ToastView(message: $toast) }
        .onAppear {
            selectedAddress = auth.user?.addresses.first(where: { $0.isDefault }) ?? auth.user?.addresses.first
        }
        .onChange(of: order.stripeClientSecret) { secret in
            guard let secret else { return }
            StripeCheckout.present(clientSecret: secret) { success in
                if success { order.onCardPaymentSuccess() } else { order.clearStripeSecret() }
            }
        }
        .onChange(of: order.mobileMoneyUrl) { url in
            guard let url, let u = URL(string: url) else { return }
            UIApplication.shared.open(u)
            order.onMobileMoneyLaunched()
        }
        .onChange(of: order.paymentMessage) { msg in
            guard let msg else { return }
            toast = msg
            order.onMobileMoneyLaunched()
        }
        .onChange(of: order.orderPlaced) { placed in
            if placed, let id = order.orderId {
                order.resetOrderPlaced()
                router.setRoot(.clientHome)
                router.push(.orderTracking(orderId: id))
            }
        }
    }

    @ViewBuilder
    private func section<C: View>(_ title: String, @ViewBuilder content: () -> C) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title).font(KFont.titleSmall.weight(.bold)).foregroundColor(KameatColors.textPrimary)
            content()
        }
    }

    private func addressCard(_ address: UserAddress) -> some View {
        HStack {
            Image(systemName: "location.fill").foregroundColor(KameatColors.gold)
            VStack(alignment: .leading, spacing: 2) {
                Text(address.label.isEmpty ? "Adresse" : address.label)
                    .font(KFont.bodyMedium.weight(.semibold)).foregroundColor(KameatColors.textPrimary)
                Text("\(address.street), \(address.postalCode) \(address.city)")
                    .font(KFont.bodySmall).foregroundColor(KameatColors.textSecondary)
            }
            Spacer()
        }
        .padding(14).background(KameatColors.surface).clipShape(RoundedRectangle(cornerRadius: 12))
    }

    private var paymentSelector: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("France").font(KFont.bodySmall.weight(.semibold)).foregroundColor(KameatColors.gold)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(franceMethods, id: \.0) { m in paymentChip(m.0, m.1) }
                }
            }
            Text("Afrique — Mobile Money").font(KFont.bodySmall.weight(.semibold)).foregroundColor(KameatColors.gold)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(africaMethods, id: \.0) { m in paymentChip(m.0, m.1) }
                }
            }
            if mobileMethods.contains(selectedPayment) {
                KameatTextField(label: "Numéro Mobile Money", text: $mobilePhone, systemIcon: "phone", keyboard: .phonePad)
            }
        }
    }

    private func paymentChip(_ method: PaymentMethod, _ label: String) -> some View {
        let selected = selectedPayment == method
        return Button { selectedPayment = method } label: {
            Text(label).font(KFont.labelMedium.weight(selected ? .bold : .regular))
                .foregroundColor(selected ? KameatColors.gold : KameatColors.textSecondary)
                .padding(.horizontal, 12).padding(.vertical, 8)
                .background(selected ? KameatColors.goldSubtle : KameatColors.surfaceVariant)
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(selected ? KameatColors.gold : .clear, lineWidth: 1.5))
        }
        .buttonStyle(.plain)
    }
}

// ── Toast réutilisable ──────────────────────────────────────────────────────────
struct ToastView: View {
    @Binding var message: String?
    var body: some View {
        if let message {
            Text(message).font(KFont.bodyMedium).foregroundColor(.white)
                .padding(.horizontal, 16).padding(.vertical, 12)
                .background(KameatColors.cardElevated).clipShape(RoundedRectangle(cornerRadius: 12))
                .shadow(radius: 8).padding(.bottom, 32)
                .transition(.move(edge: .bottom).combined(with: .opacity))
                .onAppear {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) { self.message = nil }
                }
        }
    }
}
