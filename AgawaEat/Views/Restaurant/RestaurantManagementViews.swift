import SwiftUI
import Combine

// ════════════════════════════════════════════════════════════════════════════
//  Port de RestaurantManagementScreens.kt + EditMenuItemScreen.kt
//  Chaque écran recharge le restaurant du gérant (auth.user.id) au démarrage.
// ════════════════════════════════════════════════════════════════════════════

// ── Menu Management ─────────────────────────────────────────────────────────────
struct MenuManagementView: View {
    @EnvironmentObject var router: AppRouter
    @EnvironmentObject var auth: AuthViewModel
    @StateObject private var vm = RestaurantViewModel()

    var body: some View {
        ZStack(alignment: .bottomTrailing) {
            KameatColors.background.ignoresSafeArea()
            VStack(spacing: 0) {
                KameatHeader(title: "Gestion du menu", onBack: { router.pop() })
                if vm.menuItems.isEmpty {
                    Spacer()
                    EmptyState(systemIcon: "menucard", title: "Menu vide", subtitle: "Ajoutez vos premiers plats",
                               action: AnyView(KameatButton(title: "Ajouter un plat", systemIcon: "plus") {
                                   router.push(.addMenuItem(categoryId: ""))
                               }.padding(.horizontal, 40).padding(.top, 8)))
                    Spacer()
                } else {
                    ScrollView {
                        VStack(spacing: 10) {
                            ForEach(vm.menuItems) { item in menuRow(item) }
                            Spacer().frame(height: 80)
                        }.padding(16)
                    }
                }
            }
            Button { router.push(.addMenuItem(categoryId: "")) } label: {
                HStack { Image(systemName: "plus"); Text("Ajouter un plat").font(KFont.labelLarge.weight(.bold)) }
                    .foregroundColor(KameatColors.textOnGold).padding(.horizontal, 20).frame(height: 54)
                    .background(KameatColors.gold).clipShape(Capsule())
            }
            .buttonStyle(.plain).padding(20)
        }
        .task { if let id = auth.user?.id { vm.loadOwnerRestaurant(id) } }
    }

    private func menuRow(_ item: MenuItem) -> some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 8) {
                    Text(item.name).font(KFont.bodyMedium.weight(.semibold)).foregroundColor(KameatColors.textPrimary)
                    if !item.isAvailable {
                        Text("Indisponible").font(KFont.labelSmall).foregroundColor(KameatColors.error)
                            .padding(.horizontal, 4).padding(.vertical, 2)
                            .background(KameatColors.errorSubtle).clipShape(RoundedRectangle(cornerRadius: 4))
                    }
                }
                Text(item.price.asPrice).font(KFont.bodySmall.weight(.bold)).foregroundColor(KameatColors.gold)
            }
            Spacer()
            Toggle("", isOn: Binding(get: { item.isAvailable }, set: { _ in vm.toggleMenuItemAvailability(item) }))
                .labelsHidden().tint(KameatColors.gold)
            Button { router.push(.editMenuItem(itemId: item.id ?? "")) } label: {
                Image(systemName: "pencil").foregroundColor(KameatColors.textSecondary)
            }
            Button { vm.deleteMenuItem(item.id ?? "") } label: {
                Image(systemName: "trash").foregroundColor(KameatColors.error)
            }
        }
        .padding(12)
        .background(item.isAvailable ? KameatColors.surface : KameatColors.surfaceVariant)
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }
}

// ── Add Menu Item ───────────────────────────────────────────────────────────────
struct AddMenuItemView: View {
    let categoryId: String
    @EnvironmentObject var router: AppRouter
    @EnvironmentObject var auth: AuthViewModel
    @StateObject private var vm = RestaurantViewModel()

    @State private var name = ""
    @State private var description = ""
    @State private var price = ""
    @State private var prepTime = "15"
    @State private var spicyLevel = 0
    @State private var isAvailable = true
    @State private var imageUrl = ""

    var body: some View {
        ZStack {
            KameatColors.background.ignoresSafeArea()
            VStack(spacing: 0) {
                KameatHeader(title: "Ajouter un plat", onBack: { router.pop() })
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        ImagePicker(folder: "menu/\(vm.restaurant?.id ?? "temp")", label: "📸 Ajouter une photo du plat", imageUrl: $imageUrl)
                        KameatTextField(label: "Nom du plat", text: $name, systemIcon: "fork.knife")
                        KameatTextField(label: "Description", text: $description, systemIcon: "text.alignleft")
                        HStack(spacing: 12) {
                            KameatTextField(label: "Prix (€)", text: $price, systemIcon: "eurosign", keyboard: .decimalPad)
                            KameatTextField(label: "Préparation (min)", text: $prepTime, keyboard: .numberPad)
                        }
                        spicySelector
                        Toggle(isOn: $isAvailable) {
                            Text("Disponible maintenant").font(KFont.bodyMedium).foregroundColor(KameatColors.textPrimary)
                        }.tint(KameatColors.gold)
                        if let error = vm.error { Text(error).font(KFont.bodySmall).foregroundColor(KameatColors.error) }
                        KameatButton(title: "Enregistrer le plat", systemIcon: "checkmark",
                                     enabled: !name.isEmpty && !price.isEmpty) { save() }
                    }.padding(16)
                }
            }
        }
        .task { if let id = auth.user?.id { vm.loadOwnerRestaurant(id) } }
        .onChange(of: vm.successMessage) { msg in if msg != nil { vm.clearMessages(); router.pop() } }
    }

    private var spicySelector: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Niveau de piment").font(KFont.bodyMedium.weight(.semibold)).foregroundColor(KameatColors.textPrimary)
            HStack(spacing: 8) {
                ForEach([(0, "Doux"), (1, "🌶"), (2, "🌶🌶"), (3, "🌶🌶🌶")], id: \.0) { level, label in
                    Button { spicyLevel = level } label: {
                        Text(label).font(KFont.labelSmall)
                            .foregroundColor(spicyLevel == level ? KameatColors.error : KameatColors.textSecondary)
                            .padding(.horizontal, 12).padding(.vertical, 8)
                            .background(spicyLevel == level ? KameatColors.error.opacity(0.2) : KameatColors.surfaceVariant)
                            .clipShape(Capsule())
                    }.buttonStyle(.plain)
                }
            }
        }
    }

    private func save() {
        var item = MenuItem()
        item.name = name
        item.description = description
        item.price = Double(price.replacingOccurrences(of: ",", with: ".")) ?? 0
        item.preparationTime = Int(prepTime) ?? 15
        item.spicyLevel = spicyLevel
        item.isAvailable = isAvailable
        item.categoryId = categoryId
        item.imageUrl = imageUrl
        vm.addMenuItem(item)
    }
}

// ── Edit Menu Item ──────────────────────────────────────────────────────────────
struct EditMenuItemView: View {
    let itemId: String
    @EnvironmentObject var router: AppRouter
    @EnvironmentObject var auth: AuthViewModel
    @StateObject private var vm = RestaurantViewModel()

    @State private var name = ""
    @State private var description = ""
    @State private var price = ""
    @State private var isAvailable = true
    @State private var loaded = false

    var body: some View {
        ZStack {
            KameatColors.background.ignoresSafeArea()
            VStack(spacing: 0) {
                KameatHeader(title: "Modifier le plat", onBack: { router.pop() })
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        KameatTextField(label: "Nom du plat", text: $name, systemIcon: "fork.knife")
                        KameatTextField(label: "Description", text: $description, systemIcon: "text.alignleft")
                        KameatTextField(label: "Prix (€)", text: $price, systemIcon: "eurosign", keyboard: .decimalPad)
                        Toggle(isOn: $isAvailable) {
                            Text("Disponible").font(KFont.bodyMedium).foregroundColor(KameatColors.textPrimary)
                        }.tint(KameatColors.gold)
                        KameatButton(title: "Enregistrer les modifications", systemIcon: "checkmark") {
                            vm.updateMenuItem(itemId, [
                                "name": name, "description": description,
                                "price": Double(price.replacingOccurrences(of: ",", with: ".")) ?? 0,
                                "isAvailable": isAvailable
                            ])
                            router.pop()
                        }
                    }.padding(16)
                }
            }
        }
        .task { if let id = auth.user?.id { vm.loadOwnerRestaurant(id) } }
        .onReceive(vm.$menuItems) { items in
            guard !loaded, let item = items.first(where: { $0.id == itemId }) else { return }
            name = item.name; description = item.description
            price = String(item.price); isAvailable = item.isAvailable
            loaded = true
        }
    }
}

// ── Order Management ────────────────────────────────────────────────────────────
struct OrderManagementView: View {
    @EnvironmentObject var router: AppRouter
    @EnvironmentObject var auth: AuthViewModel
    @StateObject private var vm = RestaurantViewModel()
    @State private var tab = 0

    var body: some View {
        ZStack {
            KameatColors.background.ignoresSafeArea()
            VStack(spacing: 0) {
                KameatHeader(title: "Gestion des commandes", onBack: { router.pop() })
                Picker("", selection: $tab) {
                    Text("En cours (\(vm.activeOrders.count))").tag(0)
                    Text("Historique").tag(1)
                }.pickerStyle(.segmented).padding(16)

                let orders = tab == 0 ? vm.activeOrders : vm.allOrders.filter { [.DELIVERED, .CANCELLED].contains($0.status) }
                if orders.isEmpty {
                    Spacer()
                    EmptyState(systemIcon: "bag", title: "Aucune commande",
                               subtitle: tab == 0 ? "Pas de commande en attente" : "Aucun historique")
                    Spacer()
                } else {
                    ScrollView {
                        VStack(spacing: 12) { ForEach(orders) { order in detailedOrderCard(order) } }.padding(16)
                    }
                }
            }
        }
        .task { if let id = auth.user?.id { vm.loadOwnerRestaurant(id) } }
    }

    private func detailedOrderCard(_ order: Order) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("#\(order.orderNumber)").font(KFont.titleSmall.weight(.bold)).foregroundColor(KameatColors.textPrimary)
                Spacer()
                OrderStatusBadge(status: order.status)
            }
            Text(order.clientName).font(KFont.bodySmall).foregroundColor(KameatColors.textSecondary)
            Divider().background(KameatColors.divider)
            ForEach(order.items) { item in
                HStack {
                    Text("\(item.quantity)× \(item.name)").font(KFont.bodySmall).foregroundColor(KameatColors.textPrimary)
                    Spacer()
                    Text((item.unitPrice * Double(item.quantity)).asPrice).font(KFont.bodySmall).foregroundColor(KameatColors.gold)
                }
            }
            Divider().background(KameatColors.divider)
            HStack {
                Text("Total").font(KFont.bodyMedium.weight(.bold)).foregroundColor(KameatColors.textPrimary)
                Spacer()
                Text(order.total.asPrice).font(KFont.bodyMedium.weight(.bold)).foregroundColor(KameatColors.gold)
            }
            actionButtons(order)
        }
        .padding(16).background(KameatColors.surface).clipShape(RoundedRectangle(cornerRadius: 16))
    }

    @ViewBuilder
    private func actionButtons(_ order: Order) -> some View {
        switch order.status {
        case .PENDING:
            HStack(spacing: 8) {
                KameatButton(title: "✓ Confirmer") { vm.confirmOrder(order.id ?? "") }
                Button { vm.rejectOrder(order.id ?? "") } label: {
                    Text("Refuser").font(KFont.labelMedium).foregroundColor(KameatColors.error)
                        .frame(height: 44).padding(.horizontal, 16)
                        .overlay(RoundedRectangle(cornerRadius: 10).stroke(KameatColors.error, lineWidth: 1))
                }.buttonStyle(.plain)
            }
        case .CONFIRMED:
            KameatButton(title: "Commencer la préparation") { vm.markPreparing(order.id ?? "") }
        case .PREPARING:
            KameatButton(title: "Marquer comme prêt") { vm.markReady(order.id ?? "") }
        default: EmptyView()
        }
    }
}

// ── Statistics ──────────────────────────────────────────────────────────────────
struct RestaurantStatisticsView: View {
    @EnvironmentObject var router: AppRouter
    @EnvironmentObject var auth: AuthViewModel
    @StateObject private var vm = RestaurantViewModel()

    var body: some View {
        ZStack {
            KameatColors.background.ignoresSafeArea()
            VStack(spacing: 0) {
                KameatHeader(title: "Statistiques 📊", onBack: { router.pop() })
                ScrollView {
                    VStack(spacing: 16) {
                        HStack(spacing: 12) {
                            statTile("📦", "\(vm.totalOrders)", "Total commandes", KameatColors.info)
                            statTile("⭐", (vm.restaurant?.averageRating ?? 0).asRating, "Note moyenne", KameatColors.gold)
                        }
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Plats populaires").font(KFont.titleSmall.weight(.bold)).foregroundColor(KameatColors.textPrimary)
                            let popular = vm.menuItems.filter { $0.isPopular }.prefix(5)
                            if popular.isEmpty {
                                Text("Pas encore de données").font(KFont.bodySmall).foregroundColor(KameatColors.textTertiary)
                            } else {
                                ForEach(Array(popular)) { item in
                                    HStack {
                                        Text(item.name).font(KFont.bodySmall).foregroundColor(KameatColors.textPrimary)
                                        Spacer()
                                        Text("⭐ Populaire").font(KFont.labelSmall).foregroundColor(KameatColors.gold)
                                    }
                                }
                            }
                        }
                        .padding(16).frame(maxWidth: .infinity, alignment: .leading)
                        .background(KameatColors.surface).clipShape(RoundedRectangle(cornerRadius: 16))
                    }.padding(16)
                }
            }
        }
        .task { if let id = auth.user?.id { vm.loadOwnerRestaurant(id) } }
    }

    private func statTile(_ icon: String, _ value: String, _ label: String, _ color: Color) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(icon).font(.system(size: 24))
            Text(value).font(KFont.headlineSmall.weight(.black)).foregroundColor(color)
            Text(label).font(KFont.bodySmall).foregroundColor(KameatColors.textSecondary)
        }
        .padding(16).frame(maxWidth: .infinity, alignment: .leading)
        .background(KameatColors.surface).clipShape(RoundedRectangle(cornerRadius: 16))
    }
}

// ── Live Stream ─────────────────────────────────────────────────────────────────
struct LiveStreamView: View {
    @EnvironmentObject var router: AppRouter
    @EnvironmentObject var auth: AuthViewModel
    @StateObject private var vm = RestaurantViewModel()

    private var isLive: Bool { vm.restaurant?.isLiveNow ?? false }

    var body: some View {
        ZStack {
            KameatColors.background.ignoresSafeArea()
            VStack(spacing: 20) {
                KameatHeader(title: "Live 🔴", onBack: { router.pop() })
                ZStack {
                    RoundedRectangle(cornerRadius: 20).fill(KameatColors.surface).frame(height: 240)
                    if isLive {
                        VStack(spacing: 6) {
                            Text("🔴").font(.system(size: 48))
                            Text("LIVE EN COURS").font(KFont.titleLarge.weight(.black)).foregroundColor(KameatColors.error)
                            Text("Vos fans vous regardent !").font(KFont.bodyMedium).foregroundColor(KameatColors.textSecondary)
                        }
                    } else {
                        VStack(spacing: 8) {
                            Image(systemName: "video.fill").font(.system(size: 48)).foregroundColor(KameatColors.textTertiary)
                            Text("Prêt à démarrer un Live ?").font(KFont.titleMedium.weight(.bold)).foregroundColor(KameatColors.textPrimary)
                            Text("Montrez votre cuisine en direct").font(KFont.bodyMedium).foregroundColor(KameatColors.textSecondary)
                        }
                    }
                }
                VStack(spacing: 8) {
                    socialRow("TikTok Live"); socialRow("Instagram Live"); socialRow("YouTube Live")
                }
                .padding(16).background(KameatColors.surface).clipShape(RoundedRectangle(cornerRadius: 16))
                if isLive {
                    Button { vm.toggleLiveStatus() } label: {
                        HStack { Image(systemName: "stop.circle.fill"); Text("Terminer le Live").font(KFont.labelLarge.weight(.bold)) }
                            .foregroundColor(.white).frame(maxWidth: .infinity).frame(height: 54)
                            .background(KameatColors.error).clipShape(RoundedRectangle(cornerRadius: 16))
                    }.buttonStyle(.plain)
                } else {
                    KameatButton(title: "Démarrer le Live", systemIcon: "record.circle") { vm.toggleLiveStatus() }
                }
                Spacer()
            }
            .padding(.horizontal, 24)
        }
        .task { if let id = auth.user?.id { vm.loadOwnerRestaurant(id) } }
    }

    private func socialRow(_ label: String) -> some View {
        HStack {
            Text(label).font(KFont.bodyMedium).foregroundColor(KameatColors.textPrimary)
            Spacer()
            Image(systemName: "link").foregroundColor(KameatColors.gold)
        }
    }
}

// ── Promotions ──────────────────────────────────────────────────────────────────
struct RestaurantPromotionsView: View {
    @EnvironmentObject var router: AppRouter
    @EnvironmentObject var auth: AuthViewModel
    @StateObject private var vm = RestaurantViewModel()

    var body: some View {
        ZStack(alignment: .bottomTrailing) {
            KameatColors.background.ignoresSafeArea()
            VStack(spacing: 0) {
                KameatHeader(title: "Promotions 🎁", onBack: { router.pop() })
                if vm.promotions.isEmpty {
                    Spacer()
                    EmptyState(systemIcon: "tag", title: "Aucune promotion", subtitle: "Créez des offres pour fidéliser vos clients")
                    Spacer()
                } else {
                    ScrollView {
                        VStack(spacing: 12) {
                            ForEach(vm.promotions) { promo in
                                VStack(alignment: .leading, spacing: 4) {
                                    HStack {
                                        Text(promo.code).font(KFont.titleSmall.weight(.black)).foregroundColor(KameatColors.gold)
                                        Spacer()
                                        if promo.isActive { Text("Actif").font(KFont.labelSmall).foregroundColor(KameatColors.success) }
                                    }
                                    Text(promo.title).font(KFont.bodyMedium).foregroundColor(KameatColors.textPrimary)
                                    Text("\(Int(promo.value))% • Min. \(promo.minimumOrder.asPrice)").font(KFont.bodySmall).foregroundColor(KameatColors.textSecondary)
                                }
                                .padding(14).frame(maxWidth: .infinity, alignment: .leading)
                                .background(KameatColors.surface).clipShape(RoundedRectangle(cornerRadius: 14))
                            }
                        }.padding(16)
                    }
                }
            }
        }
        .task { if let id = auth.user?.id { vm.loadOwnerRestaurant(id) } }
    }
}

// ── Restaurant Profile ──────────────────────────────────────────────────────────
struct RestaurantProfileView: View {
    @EnvironmentObject var router: AppRouter
    @EnvironmentObject var auth: AuthViewModel
    @StateObject private var vm = RestaurantViewModel()

    var body: some View {
        ZStack {
            KameatColors.background.ignoresSafeArea()
            VStack(spacing: 0) {
                KameatHeader(title: "Mon restaurant", onBack: { router.pop() })
                ScrollView {
                    let r = vm.restaurant
                    VStack(spacing: 12) {
                        InfoRow(systemIcon: "storefront", label: "Nom", value: r?.name ?? "-")
                        InfoRow(systemIcon: "text.alignleft", label: "Description", value: String((r?.description ?? "-").prefix(100)))
                        InfoRow(systemIcon: "location.fill", label: "Adresse", value: r?.address.street ?? "-")
                        InfoRow(systemIcon: "bicycle", label: "Livraison",
                                value: "\((r?.deliveryFee ?? 0).asPrice) • \(Int(r?.deliveryRadius ?? 0))km de rayon")
                        InfoRow(systemIcon: "percent", label: "Commission", value: "\(Int((r?.commissionRate ?? 0) * 100))%")
                    }
                    .padding(16).background(KameatColors.surface).clipShape(RoundedRectangle(cornerRadius: 16))
                    .padding(16)
                }
            }
        }
        .task { if let id = auth.user?.id { vm.loadOwnerRestaurant(id) } }
    }
}

// ── Restaurant Registration ─────────────────────────────────────────────────────
struct RestaurantRegistrationView: View {
    @EnvironmentObject var router: AppRouter
    @EnvironmentObject var auth: AuthViewModel
    @StateObject private var vm = RestaurantViewModel()

    @State private var name = ""
    @State private var description = ""
    @State private var phone = ""
    @State private var street = ""
    @State private var city = ""
    @State private var postalCode = ""
    @State private var selectedCuisines: Set<CuisineType> = []
    @State private var idDocUrl = ""

    var body: some View {
        ZStack {
            KameatColors.background.ignoresSafeArea()
            VStack(spacing: 0) {
                KameatHeader(title: "Créer mon restaurant", onBack: { router.pop() })
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        HStack(spacing: 8) {
                            Image(systemName: "info.circle.fill").foregroundColor(KameatColors.warning)
                            Text("Votre profil sera vérifié par notre équipe sous 24-48h.")
                                .font(KFont.bodySmall).foregroundColor(KameatColors.warning)
                        }
                        .padding(12).background(KameatColors.warningSubtle).clipShape(RoundedRectangle(cornerRadius: 12))

                        KameatTextField(label: "Nom du restaurant", text: $name, systemIcon: "storefront")
                        KameatTextField(label: "Description", text: $description, systemIcon: "text.alignleft")
                        KameatTextField(label: "Téléphone du restaurant", text: $phone, systemIcon: "phone", keyboard: .phonePad)
                        KameatTextField(label: "Adresse (rue)", text: $street, systemIcon: "location.fill")
                        HStack(spacing: 12) {
                            KameatTextField(label: "Code postal", text: $postalCode, keyboard: .numberPad)
                            KameatTextField(label: "Ville", text: $city)
                        }

                        Text("Types de cuisine").font(KFont.titleSmall.weight(.bold)).foregroundColor(KameatColors.textPrimary)
                        FlowChips(items: Array(CuisineType.allCases.prefix(12)), selected: selectedCuisines) { cuisine in
                            if selectedCuisines.contains(cuisine) { selectedCuisines.remove(cuisine) }
                            else { selectedCuisines.insert(cuisine) }
                        }

                        Text("Pièce d'identité du gérant (obligatoire)").font(KFont.titleSmall.weight(.bold)).foregroundColor(KameatColors.textPrimary)
                        ImagePicker(folder: "id_documents/\(auth.currentUserUid ?? "temp")",
                                    label: "📄 Carte d'identité ou passeport", imageUrl: $idDocUrl)

                        if let error = vm.error { Text(error).font(KFont.bodySmall).foregroundColor(KameatColors.error) }

                        KameatButton(title: "Créer mon restaurant", isLoading: vm.isLoading,
                                     enabled: !name.isEmpty && !city.isEmpty && !street.isEmpty
                                            && !selectedCuisines.isEmpty && !idDocUrl.isEmpty) { create() }
                    }.padding(16)
                }
            }
        }
    }

    private func create() {
        guard let ownerId = auth.currentUserUid else { return }
        var restaurant = Restaurant()
        restaurant.ownerId = ownerId
        restaurant.name = name
        restaurant.description = description
        restaurant.shortDescription = selectedCuisines.first?.displayName ?? ""
        restaurant.contact = RestaurantContact(phone: phone)
        var address = UserAddress(); address.street = street; address.city = city; address.postalCode = postalCode
        restaurant.address = address
        restaurant.cuisineTypes = Array(selectedCuisines)
        restaurant.ownerIdDocumentUrl = idDocUrl
        restaurant.isActive = true
        restaurant.isVerified = false  // en attente de validation admin
        vm.createOwnerRestaurant(restaurant) { success in if success { router.pop() } }
    }
}

// Petit conteneur de chips qui passe à la ligne.
struct FlowChips: View {
    let items: [CuisineType]
    let selected: Set<CuisineType>
    let onToggle: (CuisineType) -> Void

    private let columns = [GridItem(.adaptive(minimum: 110), spacing: 8)]

    var body: some View {
        LazyVGrid(columns: columns, alignment: .leading, spacing: 8) {
            ForEach(items, id: \.self) { cuisine in
                let isSel = selected.contains(cuisine)
                Button { onToggle(cuisine) } label: {
                    Text(cuisine.displayName).font(KFont.labelSmall)
                        .foregroundColor(isSel ? KameatColors.textOnGold : KameatColors.textSecondary)
                        .padding(.horizontal, 12).padding(.vertical, 8)
                        .frame(maxWidth: .infinity)
                        .background(isSel ? KameatColors.gold : KameatColors.surfaceVariant)
                        .clipShape(Capsule())
                }.buttonStyle(.plain)
            }
        }
    }
}

// ── Withdrawal ──────────────────────────────────────────────────────────────────
struct WithdrawalView: View {
    let userType: String
    @EnvironmentObject var router: AppRouter
    @StateObject private var vm = WalletViewModel()

    @State private var amount = ""
    @State private var selectedMethod: PaymentMethod = .CARD
    @State private var iban = ""
    @State private var mobileNumber = ""
    @State private var toast: String?

    private var parsedType: UserType { UserType(rawValue: userType) ?? .RESTAURANT }
    private let methods: [(PaymentMethod, String)] = [
        (.CARD, "💳 Virement bancaire (IBAN)"), (.PAYPAL, "🅿️ PayPal"),
        (.ORANGE_MONEY, "🟠 Orange Money"), (.WAVE, "🌊 Wave"),
        (.MTN_MONEY, "🟡 MTN Mobile Money"), (.MOOV_MONEY, "🔵 Moov Money")
    ]

    var body: some View {
        ZStack {
            KameatColors.background.ignoresSafeArea()
            VStack(spacing: 0) {
                KameatHeader(title: "Retirer mes gains 💳", onBack: { router.pop() })
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        VStack(spacing: 4) {
                            Text("Solde disponible").font(KFont.bodyMedium).foregroundColor(KameatColors.textOnGold.opacity(0.8))
                            Text(vm.availableBalance.asPrice).font(KFont.headlineLarge.weight(.black)).foregroundColor(KameatColors.textOnGold)
                            Text("Mise à jour en temps réel").font(KFont.bodySmall).foregroundColor(KameatColors.textOnGold.opacity(0.7))
                        }
                        .frame(maxWidth: .infinity).padding(24)
                        .background(LinearGradient.gold).clipShape(RoundedRectangle(cornerRadius: 20))

                        KameatTextField(label: "Montant à retirer (€)", text: $amount, systemIcon: "eurosign", keyboard: .decimalPad)

                        Text("Méthode de retrait").font(KFont.titleSmall.weight(.bold)).foregroundColor(KameatColors.textPrimary)
                        ForEach(methods, id: \.0) { method, label in
                            Button { selectedMethod = method } label: {
                                HStack {
                                    Text(label).font(KFont.bodyMedium).foregroundColor(KameatColors.textPrimary)
                                    Spacer()
                                    if selectedMethod == method { Image(systemName: "checkmark.circle.fill").foregroundColor(KameatColors.gold) }
                                }
                                .padding(14)
                                .background(selectedMethod == method ? KameatColors.goldSubtle : KameatColors.surface)
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                                .overlay(RoundedRectangle(cornerRadius: 12)
                                    .stroke(selectedMethod == method ? KameatColors.gold : KameatColors.divider,
                                            lineWidth: selectedMethod == method ? 1.5 : 1))
                            }.buttonStyle(.plain)
                        }

                        if selectedMethod == .CARD {
                            KameatTextField(label: "IBAN", text: $iban, systemIcon: "building.columns")
                        } else {
                            KameatTextField(label: "Numéro Mobile Money", text: $mobileNumber, systemIcon: "phone", keyboard: .phonePad)
                        }

                        KameatButton(title: "Demander le retrait", isLoading: vm.isSubmitting, enabled: !amount.isEmpty) {
                            vm.requestWithdrawal(userType: parsedType,
                                                 amount: Double(amount.replacingOccurrences(of: ",", with: ".")) ?? 0,
                                                 method: selectedMethod,
                                                 destinationDetails: selectedMethod == .CARD ? iban : mobileNumber)
                        }
                        Text("⚡ Les virements sont traités sous 24-48h ouvrées.\n🔒 Vos coordonnées bancaires sont sécurisées et chiffrées.")
                            .font(KFont.bodySmall).foregroundColor(KameatColors.textTertiary)
                    }.padding(16)
                }
            }
        }
        .overlay(alignment: .bottom) { ToastView(message: $toast) }
        .task { vm.loadBalance(userType: parsedType) }
        .onChange(of: vm.successMessage) { msg in if let msg { toast = msg; amount = ""; iban = ""; mobileNumber = ""; vm.clearMessages() } }
        .onChange(of: vm.error) { e in if let e { toast = e; vm.clearMessages() } }
    }
}
